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

use anyhow::{Context, Result};
use hurrycurry_client_net::{
    protocol::{self, Message, PacketC, PacketS, replay::ServerReplayData},
    sync::Connection,
};
use log::{debug, info, warn};
use std::{net::TcpListener, thread::sleep, time::Duration};

pub fn replay(listener: &TcpListener, mut rd: ServerReplayData) -> Result<()> {
    let mut next_event = PacketC::ReplayStart;
    let mut next_event_ts = 0.;
    let mut time = 0.;
    let mut paused = false;

    // reverse so reading can use efficient pop()
    rd.0.reverse();

    info!("ready");
    let (sock, addr) = listener.accept()?;
    info!("{addr} connected via ws");
    let mut sock = Connection::accept(sock).context("ws handshake")?;

    sock.send(PacketC::Version {
        major: *protocol::VERSION,
    })?;
    sock.send(PacketC::ReplayStart)?;

    while let Some(ps) = sock.poll_recv()? {
        for packet in ps {
            match packet {
                PacketS::Join { .. } => {
                    sock.send(PacketC::ServerMessage {
                        message: Message::Translation {
                            id: "s.replay.cannot_join".to_owned(),
                            params: vec![],
                        },
                        error: true,
                    })?;
                }
                PacketS::Idle { paused: pause } => {
                    // Cannot display server hint like in main server because cant address them to spectators.
                    paused = pause;
                    sock.send(PacketC::Pause {
                        state: pause,
                        reason: None,
                    })?
                }
                PacketS::ReplayTick { dt } => {
                    if paused {
                        continue;
                    }
                    time += dt;
                    while next_event_ts < time {
                        debug!("<- {:?}", next_event);
                        if !matches!(next_event, PacketC::SetIngame { state: false, .. }) {
                            sock.send(next_event.clone())?;
                        }

                        if let Some((t, next)) = rd.0.pop() {
                            next_event_ts = t;
                            next_event = next;
                        } else {
                            info!("reached end");
                            sock.send(PacketC::ServerMessage {
                                message: Message::Text("End of Replay".to_string()),
                                error: false,
                            })?;
                            sock.send(PacketC::ReplayStop)?;
                            next_event_ts = f32::INFINITY;
                            continue;
                        };
                    }
                }
                PacketS::Keepalive => (),
                PacketS::Ready => (),
                x => warn!("unhandled client packet: {x:?}"),
            }
        }
        sleep(Duration::from_secs_f32(0.02));
    }
    info!("{addr} left");
    Ok(())
}
