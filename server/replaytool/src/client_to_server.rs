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

use crate::io::{read_client_replay, write_server_replay};
use anyhow::{Result, anyhow, bail};
use clap::Parser;
use hurrycurry_client_net::protocol::replay::ServerReplayData;
use hurrycurry_game_sim::{
    GameSim, GameSimT,
    data::{build_gamedata, find_data_path},
};
use log::{debug, error, info};
use std::{collections::VecDeque, path::PathBuf, process::exit, time::Instant};

#[derive(Parser)]
pub struct ClientToServerArgs {
    /// Use custom data location; autodetected if omitted
    #[arg(short, long)]
    data_dir: Option<PathBuf>,
    /// Path to client replay (.hccr)
    input: PathBuf,
    /// Path to corresponding server replay; Inferred from INPUT if omitted
    output: Option<PathBuf>,
}

pub fn client_to_server(
    ClientToServerArgs {
        data_dir,
        input,
        output,
    }: ClientToServerArgs,
) -> Result<()> {
    let (header, crd) = read_client_replay(&input)?;
    if header.sim_version != *hurrycurry_game_sim::VERSION {
        bail!(
            "game sim version mismatch (v{} replay vs v{} tool)",
            header.sim_version,
            *hurrycurry_game_sim::VERSION
        );
    }

    let data_path = if let Some(d) = data_dir {
        d
    } else {
        find_data_path()?
    };

    info!("Loading game...");
    let config = header.config.ok_or(anyhow!("replay has no config"))?;
    let seed = header.seed.ok_or(anyhow!("replay has no seed"))?;
    let (gamedata, priv_gamedata) = build_gamedata(&data_path, &config, false)?;

    let mut sim = GameSim::default();
    sim.load(config, gamedata, priv_gamedata, seed);

    info!("Simulation started");
    let timer = Instant::now();

    let mut srd = ServerReplayData(Vec::new());
    let mut temp = VecDeque::new();

    let mut time = 0.;
    let mut crd_i = 0;
    loop {
        while crd_i < crd.0.len() && crd.0[crd_i].0 <= time {
            let p = crd.0[crd_i].1.clone();
            let _ = sim.handle_packet_s(p, &mut Vec::new());
            crd_i += 1;
        }
        sim.read_events(&mut temp);
        for p in temp.drain(..) {
            srd.0.push((time, p))
        }
        if sim.is_finished() {
            break;
        }
        sim.tick(0.02);
        time += 0.02;
    }
    info!("Simulation complete (took {:?})", timer.elapsed());

    if let Some(score) = header.score {
        if sim.core().score == score {
            info!("Score saved in replay is correct!");
        } else {
            error!("Score saved in replay differs from simulated score");
            debug!("simulated: {:#?}\nsaved: {:#?}", sim.core().score, score);
            exit(1);
        }
    }

    let output = output.unwrap_or_else(|| input.with_extension("hcsr"));
    write_server_replay(&output, &srd)?;

    Ok(())
}
