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
pub mod bot;
mod conveyor;
mod customers;
mod demand_sink;
mod environment_effect;
mod item_portal;
mod pedestrians;
mod player_portal;
pub mod player_portal_pair;
mod tag_minigame;

use crate::{GameSim, entities::pedestrians::Pedestrians};
use anyhow::Result;
use hurrycurry_bot::algos::ALGO_CONSTRUCTORS;
use hurrycurry_data::entities::EntityDecl;
use hurrycurry_game_core::protocol::{Character, ItemLocation, PacketC, PlayerClass, PlayerID};
use hurrycurry_locale::TrError;
use std::any::Any;

pub type DynEntity = Box<dyn Entity + Send + Sync + 'static>;
pub type Entities = Vec<DynEntity>;

pub trait Entity: Any {
    fn tick(&mut self, _game: &mut GameSim, _dt: f32) {}
    fn finished(&self) -> bool {
        false
    }
    fn constructor(&mut self, _game: &mut GameSim) {}
    fn destructor(&mut self, _game: &mut GameSim) {}
    fn interact(
        &mut self,
        _game: &mut GameSim,
        _target: Option<ItemLocation>,
        _player: PlayerID,
        _replies: &mut Vec<PacketC>,
    ) -> Result<bool, TrError> {
        Ok(false)
    }
}

pub fn construct_entity(decl: &EntityDecl) -> Option<DynEntity> {
    Some(match decl.to_owned() {
        EntityDecl::TagMinigame {
            tag_item,
            blocker_tile,
        } => Box::new(tag_minigame::TagMinigame::new(tag_item, blocker_tile)),
        EntityDecl::ItemPortal { from, to } => Box::new(item_portal::ItemPortal { from, to }),
        EntityDecl::PlayerPortal { from, to } => Box::new(player_portal::PlayerPortal { from, to }),
        EntityDecl::Conveyor {
            from,
            to,
            speed,
            only_demands,
        } => Box::new(conveyor::Conveyor {
            from,
            to,
            max_cooldown: 1. / speed.unwrap_or(2.),
            cooldown: 0.,
            only_demands,
        }),
        EntityDecl::Customers {
            scaling_factor,
            spawn_cooldown,
            rush_effect,
            ..
        } => Box::new(customers::Customers::new(
            scaling_factor.unwrap_or(0.5),
            spawn_cooldown.unwrap_or(5.),
            rush_effect,
        )),
        EntityDecl::EnvironmentEffect(config) => {
            Box::new(environment_effect::EnvironmentEffectController::new(config))
        }
        EntityDecl::Environment(names) => {
            Box::new(environment_effect::EnvironmentController(names))
        }
        EntityDecl::Pedestrians {
            from,
            to,
            spawn_rate,
            speed,
        } => Box::new(Pedestrians::new(
            from,
            to,
            spawn_rate,
            16,
            speed.unwrap_or(0.5),
        )),
        EntityDecl::DemandSink { pos } => Box::new(demand_sink::DemandSink { pos }),
        // EntityDecl::CtfMinigame {
        //     spawnpoints,
        //     item_indices,
        //     ..
        // } => Box::new(ctf_minigame::CtfMinigame::new(&spawnpoints, &item_indices)),
        EntityDecl::PlayerPortalPair {
            a,
            b,
            in_tile,
            neutral_tile,
            out_tile,
        } => Box::new(player_portal_pair::PlayerPortalPair::new(
            a,
            b,
            in_tile,
            neutral_tile,
            out_tile,
        )),

        EntityDecl::Bot { name: search_name } => {
            let (name, cons) = ALGO_CONSTRUCTORS
                .iter()
                .find(|(name, _)| *name == search_name.as_str())
                .unwrap_or(&ALGO_CONSTRUCTORS[0]);

            Box::new(bot::BotDriver::new(
                format!("{name}-bot"),
                Character {
                    chef_id: 0,
                    color: 0,
                    hairstyle: 0,
                    headwear: 0,
                },
                PlayerClass::Bot,
                cons,
                None,
            ))
        }
        _ => return None,
    })
}
