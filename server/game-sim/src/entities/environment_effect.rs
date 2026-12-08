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
use hurrycurry_data::entities::EnvironmentEffect;
use hurrycurry_game_core::protocol::{DHashSet, PacketC};
use rand::{Rng, RngExt};

#[derive(Clone, Debug)]
pub struct EnvironmentEffectController {
    config: EnvironmentEffect,
    next_transition: f32,
    active: bool,
}

impl EnvironmentEffectController {
    pub fn new(config: EnvironmentEffect) -> Self {
        Self {
            next_transition: config.on,
            active: false,
            config,
        }
    }
}

fn random_gauss(rng: &mut dyn Rng) -> f32 {
    [(); 12].map(|()| rng.random::<f32>()).iter().sum::<f32>() - 6.
}

impl Entity for EnvironmentEffectController {
    fn tick(&mut self, game: &mut GameSim, dt: f32) {
        self.next_transition -= dt;
        if self.next_transition < 0. {
            if self.active {
                self.next_transition +=
                    self.config.off + random_gauss(&mut game.rng) * self.config.off_stdev;
                self.active = false;
                game.game.environment_effects.remove(&self.config.name);
            } else {
                self.next_transition +=
                    self.config.on + random_gauss(&mut game.rng) * self.config.on_stdev;
                self.active = true;
                game.game
                    .environment_effects
                    .insert(self.config.name.clone());
            }
            game.events.push_back(PacketC::Environment {
                effects: game.game.environment_effects.clone(),
            })
        }
    }
}

#[derive(Debug, Clone)]
pub struct EnvironmentController(pub Vec<String>);
impl Entity for EnvironmentController {
    fn constructor(&mut self, game: &mut GameSim) {
        game.game.environment_effects.extend(self.0.clone());
        game.events.push_back(PacketC::Environment {
            effects: game.game.environment_effects.clone(),
        })
    }
    fn destructor(&mut self, game: &mut GameSim) {
        game.game.environment_effects.clear();
        game.events.push_back(PacketC::Environment {
            effects: DHashSet::default(),
        })
    }
}
