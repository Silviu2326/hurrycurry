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
use crate::GameSim;
use hurrycurry_game_core::protocol::glam::IVec2;

#[derive(Debug, Clone)]
pub struct Conveyor {
    pub(super) from: IVec2,
    pub(super) to: IVec2,
    pub(super) cooldown: f32,
    pub(super) max_cooldown: f32,
    pub(super) only_demands: bool,
}

impl Entity for Conveyor {
    fn tick(&mut self, game: &mut GameSim, dt: f32) {
        if let Some(from) = game.game.tiles.get(&self.from)
            && let Some(item) = &from.item
            && (!self.only_demands || game.game.data.demands.iter().any(|d| d.input == item.kind))
        {
            self.cooldown += dt;
            if self.cooldown < self.max_cooldown {
                return;
            }
            self.cooldown = 0.;

            game.move_item(self.from, self.to);
        }
    }
}
