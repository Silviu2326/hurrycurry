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

use std::path::PathBuf;

use anyhow::Result;
use clap::Parser;
use hurrycurry_client_net::protocol::GameConfig;
use hurrycurry_game_sim::{
    GameSim, GameSimT,
    data::{build_gamedata, find_data_path, map_list},
};
use log::{error, info, warn};

#[derive(Parser)]
pub struct TestMapArgs {
    /// Use custom data location; autodetected if omitted
    #[arg(short, long)]
    data_dir: Option<PathBuf>,
}

pub fn test_map(args: TestMapArgs) -> Result<()> {
    let data_path = if let Some(d) = args.data_dir {
        d
    } else {
        find_data_path()?
    };

    for map in map_list(&data_path)? {
        let config = GameConfig {
            map: map.clone(),
            bots: ["simple", "dishwasher", "waiter"]
                .map(String::from)
                .to_vec(),
            hand_count: None,
            timer: None,
        };

        info!("Running simulation for {map:?}");
        let (gamedata, priv_gamedata) = match build_gamedata(&data_path, &config, false) {
            Ok(a) => a,
            Err(e) => {
                error!("{map}: Failed to load: {e:#}");
                continue;
            }
        };

        let mut sim = GameSim::default();
        sim.load(config, gamedata, priv_gamedata, 0);

        while !sim.is_finished() {
            sim.tick(0.02);
        }

        let score = &sim.core().score;
        info!(
            "Points: {} ({}i, {}a, {}p)",
            score.points, score.instant_recipes, score.active_recipes, score.passive_recipes
        );
        if score.points <= 0 {
            warn!("{map}: Bots were unable to gain points ({})", score.points)
        }
    }

    Ok(())
}
