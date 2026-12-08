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
use hurrycurry_bot::algos::Customer;
use hurrycurry_game_core::protocol::{Character, PlayerClass, TileIndex};
use rand::RngExt;

pub struct Customers {
    customers: Vec<BotDriver<Customer>>,
    current_spawn_cooldown: f32,
    spawn_cooldown: f32,
    chair_count: Option<usize>,
    scaling_factor: f32,
    rush_effect: Option<String>,
}

impl Customers {
    pub fn new(scaling_factor: f32, spawn_cooldown: f32, rush_effect: Option<String>) -> Self {
        Self {
            customers: Vec::new(),
            current_spawn_cooldown: 0.,
            spawn_cooldown,
            chair_count: None,
            rush_effect,
            scaling_factor,
        }
    }
}

impl Entity for Customers {
    fn tick(&mut self, game: &mut GameSim, dt: f32) {
        let chairs = *self.chair_count.get_or_insert_with(|| {
            game.game
                .tile_index
                .get(
                    &game
                        .game
                        .data
                        .get_tile_by_name("chair")
                        .unwrap_or(TileIndex(0)),
                )
                .map_or(0, |c| c.len())
        });
        let rush = self
            .rush_effect
            .as_ref()
            .is_some_and(|effect| game.game.environment_effects.contains(effect));
        let normal_limit = (self.scaling_factor * chairs as f32).max(1.) as usize;
        let max_count = if rush {
            chairs.max(normal_limit)
        } else {
            normal_limit
        };

        self.current_spawn_cooldown -= if rush { 2. * dt } else { dt };
        self.current_spawn_cooldown = self.current_spawn_cooldown.max(0.);
        if self.customers.len() < max_count && self.current_spawn_cooldown <= 0. {
            self.current_spawn_cooldown =
                self.spawn_cooldown + game.rng.random::<f32>() * self.spawn_cooldown;
            let seed = game.rng.random();
            let bot = BotDriver::new(
                "".to_string(),
                Character {
                    chef_id: 0,
                    color: game.rng.random(),
                    hairstyle: game.rng.random(),
                    headwear: 0,
                },
                PlayerClass::Customer,
                move |id| Customer::new(id, seed),
                None,
            );
            self.customers.push(bot)
        }
        for bot in &mut self.customers {
            bot.tick(game, dt);
        }
        self.customers.retain(|c| !c.finished());
    }

    fn destructor(&mut self, game: &mut GameSim) {
        for mut e in self.customers.drain(..) {
            e.destructor(game);
        }
    }
}
