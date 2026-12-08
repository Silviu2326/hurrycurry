/*
    Hurry Curry! - a game about cooking
    Copyright (C) 2026 Hurry Curry! Contributors

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU Affero General Public License as published by
    the Free Software Foundation, version 3 of the License only.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU Affero General Public License for more details.

    You should have received a copy of the GNU Affero General Public License
    along with this program.  If not, see <https://www.gnu.org/licenses/>.

*/
use super::Entity;
use crate::{GameSim, GameSimT};
use hurrycurry_bot::{BotAlgo, DynBotAlgo, PacketSink};
use hurrycurry_game_core::protocol::{
    Character, PacketC, PacketS, PlayerClass, PlayerID, glam::Vec2,
};
use log::{debug, warn};
use std::{any::Any, collections::VecDeque};

pub type DynBotDriver = BotDriver<DynBotAlgo>;

pub enum BotDriver<T> {
    Joining {
        name: String,
        character: Character,
        class: PlayerClass,
        constructor: Option<Box<dyn FnOnce(PlayerID) -> T + Send + Sync>>,
        custom_spawn: Option<Vec2>,
    },
    Running {
        state: T,
        id: PlayerID,
    },
    Left,
}

impl<T: BotAlgo> BotDriver<T> {
    pub fn new(
        name: String,
        character: Character,
        class: PlayerClass,
        constructor: impl FnOnce(PlayerID) -> T + 'static + Send + Sync,
        custom_spawn: Option<Vec2>,
    ) -> Self {
        Self::Joining {
            character,
            class,
            constructor: Some(Box::new(constructor)),
            custom_spawn,
            name,
        }
    }
}
impl<T: BotAlgo + Any> Entity for BotDriver<T> {
    fn finished(&self) -> bool {
        matches!(self, Self::Left)
    }
    fn tick(&mut self, game: &mut GameSim, dt: f32) {
        match self {
            BotDriver::Joining {
                name,
                character,
                class,
                constructor,
                custom_spawn,
            } => {
                let mut replies = Vec::new();
                if let Err(e) = game.handle_packet_s(
                    PacketS::Join {
                        name: name.to_string(),
                        character: *character,
                        class: *class,
                        id: None,
                        position: *custom_spawn,
                    },
                    &mut replies,
                ) {
                    warn!("Error joining bot: {e}");
                }
                if let Some(p) = replies.first()
                    && let PacketC::Joined { id } = p
                {
                    debug!("enter {id}");
                    *self = BotDriver::Running {
                        state: constructor.take().unwrap()(*id),
                        id: *id,
                    };
                }
            }
            BotDriver::Running { state, id } => {
                let mut out = VecDeque::new();
                state.tick(PacketSink::new(&mut out), &game.game, dt);
                for p in out {
                    if let Err(e) = game.handle_packet_s(p, &mut Vec::new()) {
                        warn!("Error ticking bot: {e}")
                    }
                }
                if state.is_finished() {
                    debug!("leave {id}");
                    if let Err(e) =
                        game.handle_packet_s(PacketS::Leave { player: *id }, &mut Vec::new())
                    {
                        warn!("Error leaving bot: {e}")
                    }
                    *self = BotDriver::Left
                }
            }
            BotDriver::Left => (),
        }
    }
    fn destructor(&mut self, game: &mut GameSim) {
        if let Self::Running { id, .. } = self
            && let Err(e) = game.handle_packet_s(PacketS::Leave { player: *id }, &mut Vec::new())
        {
            warn!("Error leaving bot: {e}")
        }
    }
}
