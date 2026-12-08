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

mod button;
mod campaign;
pub mod tutorial;

use crate::server::Server;
use anyhow::Result;
use button::Button;
use campaign::{Gate, Map};
use hurrycurry_game_sim::{
    core::protocol::{ItemLocation, PacketC, PlayerID},
    data::entities::EntityDecl,
};
use hurrycurry_locale::TrError;
use std::any::Any;

pub type DynEntity = Box<dyn Entity + Send + Sync + 'static>;
pub type Entities = Vec<DynEntity>;

#[allow(unused)]
pub trait Entity: Any {
    fn tick(&mut self, server: &mut Server, dt: f32) -> Result<(), TrError> {
        Ok(())
    }
    fn finished(&self) -> bool {
        false
    }
    fn constructor(&mut self, server: &mut Server) {}
    fn destructor(&mut self, server: &mut Server) {}
    fn interact(
        &mut self,
        server: &mut Server,
        replies: &mut Vec<PacketC>,
        target: Option<ItemLocation>,
        player: PlayerID,
    ) -> Result<bool, TrError> {
        Ok(false)
    }
}

pub fn construct_entity(decl: &EntityDecl) -> Option<DynEntity> {
    Some(match decl.to_owned() {
        EntityDecl::Button {
            pos,
            action,
            enabled_states,
        } => Box::new(Button {
            pos,
            action,
            last_vote_active: true,
            enabled_states,
        }),
        EntityDecl::Map { name, pos } => Box::new(Map { pos, name }),
        EntityDecl::Gate {
            condition,
            pos,
            blocker_tile,
        } => Box::new(Gate {
            condition,
            unlocked: false,
            pos,
            blocker_tile,
            active: true,
        }),
        _ => return None,
    })
}
