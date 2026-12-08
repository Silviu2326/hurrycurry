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

use crate::{Game, Involvement, Item, Player, movement::MovementBase};
use hurrycurry_protocol::{PacketC, RecipeIndex};
use std::sync::Arc;

impl Game {
    pub fn apply_packet_c(&mut self, packet: PacketC) {
        match packet {
            PacketC::GameData(data) => {
                self.data = Arc::new(*data);
            }
            PacketC::AddPlayer {
                id,
                position,
                character,
                class,
                name,
            } => {
                self.players.insert(
                    id,
                    Player {
                        name,
                        character,
                        class,
                        interacting: None,
                        items: (0..self.data.hand_count).map(|_| None).collect(),
                        communicate_persist: None,
                        movement: MovementBase::new(position),
                        movement_input_changed: false,
                        movement_must_sync: false,
                    },
                );
            }
            PacketC::RemovePlayer { id, .. } => {
                self.players.remove(&id);
            }
            PacketC::Movement {
                player,
                pos,
                rot,
                boost,
                dir,
                ..
            } => {
                if let Some(p) = self.players.get_mut(&player) {
                    p.movement.input_direction = dir;
                    p.movement.input_boost = boost;
                    p.movement.position = pos;
                    p.movement.rotation = rot;
                }
            }
            PacketC::MoveItem { from, to } => {
                if let Some(item) = self.get_item(to).map(|e| e.take()) {
                    if let Some(to) = self.get_item(from) {
                        *to = item;
                    } else {
                        // TODO perhaps restore to original position?
                    }
                }
            }
            PacketC::SetItem { location, item } => {
                let location = self.get_item(location);
                if let Some(location) = location {
                    *location = item.map(|kind| Item { kind, active: None });
                }
            }
            PacketC::ClearProgress { item } => {
                if let Some(Some(item)) = self.get_item(item) {
                    item.active = None;
                }
            }
            PacketC::SetProgress {
                item,
                position,
                players,
                speed,
                warn,
            } => {
                if let Some(Some(item)) = self.get_item(item) {
                    item.active = Some(Involvement {
                        players,
                        speed,
                        warn,
                        position,
                        recipe: RecipeIndex(0),
                    });
                }
            }
            PacketC::UpdateMap { changes } => {
                for (pos, tiles) in changes {
                    self.set_tile(pos, tiles);
                }
            }
            PacketC::Communicate {
                player,
                message,
                timeout,
            } => {
                if let Some(timeout) = &timeout
                    && let Some(player) = self.players.get_mut(&player)
                {
                    player.communicate_persist = message.to_owned().map(|m| (m, *timeout));
                }
            }
            PacketC::Score(score) => {
                self.score = score;
            }
            PacketC::Environment { effects } => {
                self.environment_effects = effects.into_iter().collect();
            }
            _ => (),
        }
    }
}
