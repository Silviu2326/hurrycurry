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
use crate::{
    BotAlgo, PacketSink,
    pathfinding::{Path, find_path},
};
use hurrycurry_game_core::{
    Game,
    protocol::{PlayerID, glam::IVec2},
};

pub struct Pedestrian {
    from: IVec2,
    to: IVec2,
    path: Path,
    me: PlayerID,
    done: bool,
    speed: f32,
}

impl Pedestrian {
    pub fn new(me: PlayerID, from: IVec2, to: IVec2, speed: f32) -> Self {
        Self {
            from,
            to,
            speed,
            path: Path::EMPTY,
            done: false,
            me,
        }
    }
}
impl BotAlgo for Pedestrian {
    fn tick(&mut self, mut out: PacketSink, game: &Game, dt: f32) {
        if self.path.is_done() {
            self.path = find_path(game, self.from, self.to).unwrap_or(Path::EMPTY);
        }
        let Some(player) = game.players.get(&self.me) else {
            return;
        };
        self.path.update(
            &mut out,
            self.me,
            player.movement.position,
            dt,
            self.speed,
            false,
        );
        if self.path.is_done() {
            self.done = true
        }
    }
    fn is_finished(&self) -> bool {
        self.done
    }
}
