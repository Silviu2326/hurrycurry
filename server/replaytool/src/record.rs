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

use anyhow::Result;
use hurrycurry_client_net::{
    protocol::{Gamedata, PacketC, PacketS, replay::ServerReplayData},
    sync::Connection,
};
use log::info;
use std::{
    io::{Write, stderr},
    thread::sleep,
    time::{Duration, Instant},
};

pub fn record(url: &str) -> Result<ServerReplayData> {
    info!("Connecting to {url:?}...");
    let mut conn = Connection::connect(url)?;
    info!("Connected");
    let start = Instant::now();
    let mut counter = 0;
    let mut last_keepalive = Instant::now();

    let mut packets = Vec::new();
    let mut recording = false;

    'record: while let Some(ps) = conn.poll_recv()? {
        for packet in ps {
            let is_end = matches!(packet, PacketC::SetIngame { state: false, .. });
            let is_start = matches!(packet, PacketC::SetIngame { state: true, .. });
            let is_game_start = matches!(packet, PacketC::GameData(ref g) if matches!(**g, Gamedata { is_lobby: false, .. }));

            if is_start {
                conn.send(PacketS::Ready)?;
            }
            if is_game_start {
                info!("Recording started");
                recording = true;
            }
            if last_keepalive.elapsed().as_secs_f32() > 1. {
                last_keepalive = Instant::now();
                conn.send(PacketS::Keepalive)?;
            }

            if recording {
                packets.push((start.elapsed().as_secs_f32(), packet));
                counter += 1;
                eprint!("{counter} packets recorded\r");
                stderr().flush().unwrap();
            } else {
                eprint!("waiting for game to start\r");
                stderr().flush().unwrap();
            }
            if recording && is_end {
                info!("Recording stopped ({} packets)", packets.len());
                break 'record;
            }
        }
        sleep(Duration::from_secs_f32(0.02));
    }

    Ok(ServerReplayData(packets))
}
