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
use crate::server::Server;
use anyhow::Result;
use hurrycurry_game_sim::{
    GameSimT,
    core::protocol::{ItemLocation, Menu, PacketC, PacketS, PlayerID, TileIndex, glam::IVec2},
    data::entities::ButtonAction,
};
use hurrycurry_locale::TrError;

#[derive(Debug, Clone)]
pub struct Button {
    pub pos: IVec2,
    pub action: ButtonAction,
    pub last_vote_active: bool,
    pub enabled_states: Option<[TileIndex; 2]>,
}

impl Entity for Button {
    fn interact(
        &mut self,
        server: &mut Server,
        replies: &mut Vec<PacketC>,
        pos: Option<ItemLocation>,
        player: PlayerID,
    ) -> Result<bool, TrError> {
        if pos == Some(ItemLocation::Tile(self.pos)) {
            match self.action {
                ButtonAction::Book => {
                    replies.push(PacketC::Menu(Menu::Book(server.game.book().clone())));
                }
                ButtonAction::VoteYes => {
                    server.packet_loopback.push_back(PacketS::CastVote {
                        player,
                        agree: true,
                    });
                }
                ButtonAction::VoteNo => {
                    server.packet_loopback.push_back(PacketS::CastVote {
                        player,
                        agree: false,
                    });
                }
                ButtonAction::MapSelector => {
                    replies.push(PacketC::Menu(Menu::MapSelector));
                }
            }
            return Ok(true);
        }
        Ok(false)
    }

    fn tick(&mut self, server: &mut Server, _dt: f32) -> Result<(), TrError> {
        if let Some([disabled, enabled]) = self.enabled_states
            && matches!(self.action, ButtonAction::VoteNo | ButtonAction::VoteYes)
        {
            let vote_active = server.vote_state.is_active();
            if vote_active != self.last_vote_active {
                self.last_vote_active = vote_active;
                if vote_active {
                    server.game.sim_mut().remove_tile_part(self.pos, disabled);
                    server.game.sim_mut().add_tile_part(self.pos, enabled);
                } else {
                    server.game.sim_mut().remove_tile_part(self.pos, enabled);
                    server.game.sim_mut().add_tile_part(self.pos, disabled);
                }
            }
        }
        Ok(())
    }
}
