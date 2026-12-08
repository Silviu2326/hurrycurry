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

use super::{Entity, bot::BotDriver};
use crate::GameSim;
use hurrycurry_bot::algos::pedestrian::Pedestrian;
use hurrycurry_game_core::protocol::{
    Character, PlayerClass,
    glam::{IVec2, Vec2, ivec2},
};
use rand::RngExt;
use std::ops::Range;

pub struct Pedestrians {
    pedestrians: Vec<BotDriver<Pedestrian>>,
    current_spawn_cooldown: f32,
    spawn_cooldown: f32,
    limit: usize,
    speed: f32,
    from: Range<IVec2>,
    to: Range<IVec2>,
}

impl Pedestrians {
    pub fn new(
        from: Range<IVec2>,
        to: Range<IVec2>,
        spawn_rate: f32,
        limit: usize,
        speed: f32,
    ) -> Self {
        Self {
            limit,
            speed,
            from,
            to,
            pedestrians: Vec::new(),
            current_spawn_cooldown: 0.,
            spawn_cooldown: 1. / spawn_rate,
        }
    }
}

impl Entity for Pedestrians {
    fn tick(&mut self, game: &mut GameSim, dt: f32) {
        self.current_spawn_cooldown -= dt;
        self.current_spawn_cooldown = self.current_spawn_cooldown.max(0.);
        if self.pedestrians.len() < self.limit && self.current_spawn_cooldown <= 0. {
            self.current_spawn_cooldown =
                self.spawn_cooldown * (0.8 + game.rng.random::<f32>() * 0.4);

            let from = ivec2(
                game.rng.random_range(self.from.start.x..=self.from.end.x),
                game.rng.random_range(self.from.start.y..=self.from.end.y),
            );
            let to = ivec2(
                game.rng.random_range(self.to.start.x..=self.to.end.x),
                game.rng.random_range(self.to.start.y..=self.to.end.y),
            );
            let speed = self.speed * (0.8 + game.rng.random::<f32>() * 0.4);

            let bot = BotDriver::new(
                "".to_string(),
                Character {
                    chef_id: 0,
                    color: game.rng.random(),
                    hairstyle: game.rng.random(),
                    headwear: 0,
                },
                PlayerClass::Customer,
                move |id| Pedestrian::new(id, from, to, speed),
                Some(from.as_vec2() + Vec2::splat(0.5)),
            );
            self.pedestrians.push(bot)
        }
        for bot in &mut self.pedestrians {
            bot.tick(game, dt);
        }
        self.pedestrians.retain(|c| !c.finished());
    }

    fn destructor(&mut self, game: &mut GameSim) {
        for mut e in self.pedestrians.drain(..) {
            e.destructor(game);
        }
    }
}
