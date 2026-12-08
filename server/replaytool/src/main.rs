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

pub mod client_to_server;
pub mod io;
pub mod record;
pub mod render;
pub mod replay;
pub mod test_map;

use crate::{
    client_to_server::{ClientToServerArgs, client_to_server},
    io::{
        read_client_replay, read_replay_header, read_server_replay, server_replay_filename,
        write_server_replay,
    },
    record::record,
    render::{RenderArgs, render},
    replay::replay,
    test_map::{TestMapArgs, test_map},
};
use anyhow::{Context, Result};
use clap::Parser;
use hurrycurry_client_net::protocol::PacketS;
use log::{LevelFilter, info, warn};
use std::{collections::HashSet, net::TcpListener, path::PathBuf, thread::sleep, time::Duration};

#[derive(Parser)]
enum Args {
    /// Connects as a spectator and saves the server packets
    Record {
        /// Dont stop after the first game but restart instead
        #[arg(short, long)]
        r#loop: bool,
        /// Server to connect to
        url: String,
        /// Output file name (or directory if loop is enabled); Automatically chosen if omitted
        output: Option<PathBuf>,
    },
    /// Starts a local server that replays previously recorded server packets
    Replay { input: PathBuf },
    /// Renders a replay to video using a replay server and a client in movie mode
    Render(#[command(flatten)] RenderArgs),
    /// Convert client replays to server replays by simulating the full game
    #[clap(alias = "c2s")]
    ClientToServer(#[command(flatten)] ClientToServerArgs),
    /// Test maps by simulating games with bots
    TestMaps(#[command(flatten)] TestMapArgs),
    /// Display replay metadata
    Info {
        /// Path to server replay or client replay file
        input: PathBuf,
        /// Print players names (client replay only)
        #[arg(short, long)]
        players: bool,
        /// Output as JSON
        #[arg(short, long)]
        json: bool,
    },
}

fn main() -> Result<()> {
    env_logger::builder()
        .filter_level(LevelFilter::Info)
        .parse_env("LOG")
        .init();

    match Args::parse() {
        Args::Record {
            url,
            output,
            r#loop,
        } => {
            if r#loop {
                loop {
                    match record(&url) {
                        Ok(rd) => {
                            let path = output
                                .clone()
                                .unwrap_or(".".into())
                                .join(server_replay_filename(&rd));
                            write_server_replay(&path, &rd).context("write replay")?;
                        }
                        Err(e) => {
                            warn!("recording failed: {e:#}");
                            sleep(Duration::from_secs(1));
                        }
                    }
                    info!("restarting...");
                }
            } else {
                let rd = record(&url).context("record replay")?;
                let path = output.unwrap_or_else(|| server_replay_filename(&rd).into());
                write_server_replay(&path, &rd).context("write replay")?;
            }
        }

        Args::Replay { input } => {
            let listener = TcpListener::bind("127.0.0.1:27032")?;
            info!("listening for websockets on {}", listener.local_addr()?);
            loop {
                let (_header, rd) = read_server_replay(&input)?;
                replay(&listener, rd)?;
            }
        }
        Args::Render(a) => {
            render(a)?;
        }
        Args::ClientToServer(a) => {
            client_to_server(a)?;
        }
        Args::TestMaps(a) => {
            test_map(a)?;
        }
        Args::Info {
            input,
            players,
            json,
        } => {
            let (header, _) = read_replay_header(&input)?;

            let players = if players {
                let mut players = HashSet::new();
                let (_, data) = read_client_replay(&input)?;
                for (_, p) in data.0 {
                    match p {
                        PacketS::Join { name, .. } => players.insert(name),
                        _ => false,
                    };
                }
                Some(players)
            } else {
                None
            };

            if json {
                println!("{}", serde_json::to_string(&header)?);
            } else {
                println!("Replay Type: {:?}", header.r#type);
                println!("Protocol Version: {:?}", header.protocol_version);
                if header.sim_version != 0 {
                    println!("Simulation Version: {:?}", header.sim_version);
                }
                if let Some(seed) = header.seed {
                    println!("Seed: {seed:?}");
                }
            }
            if let Some(players) = players {
                if json {
                    println!("{}", serde_json::to_string(&players)?)
                } else {
                    println!(
                        "Players: {}",
                        players.into_iter().collect::<Vec<_>>().join(", ")
                    )
                }
            }
        }
    }
    Ok(())
}
