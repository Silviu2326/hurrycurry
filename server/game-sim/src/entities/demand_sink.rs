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

use crate::{GameSim, entities::Entity};
use hurrycurry_game_core::protocol::{Effect, ItemLocation, PacketC, glam::IVec2};

pub struct DemandSink {
    pub pos: IVec2,
}
impl Entity for DemandSink {
    fn tick(&mut self, game: &mut GameSim, _dt: f32) {
        let Some(tile) = game.game.tiles.get(&self.pos) else {
            return;
        };
        let Some(item) = &tile.item else {
            return;
        };
        if let Some(demand) = game.game.data.demands.iter().find(|d| d.input == item.kind) {
            game.game.score.demands_completed += 1;
            game.game.score.points += demand.points;
            game.score_changed = true;
            game.events.push_back(PacketC::Effect {
                effect: Effect::Satisfied,
                location: ItemLocation::Tile(self.pos),
            });
            game.events.push_back(PacketC::Effect {
                effect: Effect::Points {
                    amount: demand.points,
                },
                location: ItemLocation::Tile(self.pos),
            });
            game.set_item(ItemLocation::Tile(self.pos), None);
        }
    }
}
