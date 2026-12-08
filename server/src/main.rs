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
use anyhow::{Context, Result, anyhow};
use clap::Parser;
use futures_util::{SinkExt, StreamExt};
use hurrycurry_game_sim::{
    core::protocol::{GameConfig, PacketC, PacketS},
    data::find_data_path,
};
use hurrycurry_locale::trm;
use hurrycurry_server::{
    ConnectionID,
    benchmark::benchmark,
    server::{Server, ServerConfig},
};
use log::{LevelFilter, debug, info, trace, warn};
use std::{net::SocketAddr, path::PathBuf, process::exit, sync::Arc, time::Duration};
use tokio::{
    io::{AsyncWriteExt, BufWriter},
    net::{TcpListener, TcpStream},
    spawn,
    sync::{RwLock, broadcast},
    time::{interval, sleep},
};
use tokio_tungstenite::{WebSocketStream, tungstenite::Message};

#[derive(Parser)]
pub(crate) struct Args {
    /// Print server version, then exit
    #[arg(short, long)]
    version: bool,
    /// Set the path to the game data directory, autodetected if ommitted
    #[arg(short, long)]
    data_dir: Option<PathBuf>,
    /// Set the address on which the server should listen
    #[arg(short, long, default_value = "[::]:27032")]
    listen: SocketAddr,
    /// Map name to use as lobby
    #[arg(long, default_value = "lobby")]
    lobby: String,
    /// Inactivity timeout in seconds
    #[arg(long, default_value_t = 60.)]
    inactivity_timeout: f32,
    /// Minimum time between initiating votes per player
    #[arg(long, default_value_t = 5.)]
    vote_initiate_cooldown: f32,
    /// Duration after which votes are counted up even if no majority was found
    #[arg(long, default_value_t = 20.)]
    vote_timeout: f32,
    /// Always accept votes immediatly
    #[arg(long)]
    skip_voting: bool,
    /// Registers this server to the public server registry
    #[arg(long)]
    #[cfg(feature = "register")]
    register: bool,
    /// Enables the mDNS responder for local network discovery
    #[cfg(feature = "mdns")]
    #[arg(long)]
    mdns: bool,
    /// Enables automatic gateway port forwarding using UPnP
    #[cfg(feature = "upnp")]
    #[arg(long)]
    upnp: bool,
    /// Server name
    #[arg(long, short = 'N', default_value = "A Hurry Curry! Server")]
    server_name: String,
    /// Message of the day
    #[arg(long, short = 'M')]
    motd: Option<String>,
    /// URI for connecting remotely for registry submission
    #[cfg(feature = "register")]
    #[arg(long)]
    register_uri: Option<String>,
    /// Do not register using IPv4
    #[cfg(feature = "register")]
    #[arg(long)]
    register_disable_ip4: bool,
    /// Do not register using IPv6
    #[cfg(feature = "register")]
    #[arg(long)]
    register_disable_ip6: bool,
    /// Address of registry server to use when registering
    #[cfg(feature = "register")]
    #[arg(long, default_value = "https://registry.hurrycurry.org")]
    registry_server: String,
    /// Simulation steps per second. Too low values can result in unreliable collisions.
    #[arg(long, default_value = "50.0")]
    tickrate: f32,
    /// Time scaling factor to run server simulation faster or slower than realtime.
    #[cfg(feature = "cheats")]
    #[arg(long, default_value = "1.")]
    timescale: f32,
    /// Run benchmarks, then exit
    #[arg(long)]
    benchmark: bool,
    /// Save client replays to this directory
    #[arg(long)]
    save_replays: Option<PathBuf>,
}

fn main() -> Result<()> {
    env_logger::builder()
        .filter_level(LevelFilter::Info)
        .parse_env("LOG")
        .init();

    let args = Args::parse();

    let version = env!("CARGO_PKG_VERSION");
    let distribution = option_env!("HURRYCURRY_DISTRIBUTION").unwrap_or("unknown");
    if args.version {
        println!("{version} ({distribution})");
        exit(0);
    }
    info!("Starting Hurry Curry! Server {version} ({distribution})");

    let data_path = if let Some(d) = args.data_dir.clone() {
        d
    } else {
        find_data_path()?
    };

    if args.benchmark {
        benchmark(data_path)?;
        exit(0);
    }

    tokio::runtime::Builder::new_multi_thread()
        .enable_all()
        .build()?
        .block_on(run(data_path, args))?;
    Ok(())
}

async fn run(data_path: PathBuf, args: Args) -> anyhow::Result<()> {
    let ws_listener = TcpListener::bind(args.listen).await?;
    info!("Listening for websockets on {}", ws_listener.local_addr()?);

    let (tx, _) = broadcast::channel::<Option<PacketC>>(128 * 1024);

    let dt = 1. / args.tickrate;
    let config = ServerConfig {
        replay_dir: args.save_replays,
        inactivity_timeout: args.inactivity_timeout,
        lobby: args.lobby,
        data_path,
        motd: args.motd,
        name: args.server_name.clone(),
        vote_initiate_cooldown: args.vote_initiate_cooldown,
        vote_timeout: args.vote_timeout,
        skip_voting: args.skip_voting,
        #[cfg(feature = "cheats")]
        timescale: args.timescale,
    };

    let mut state = Server::new(config, tx)?;
    state
        .load(GameConfig {
            map: state.config.lobby.clone(),
            ..Default::default()
        })
        .map_err(|e| anyhow!("{e}"))
        .context("initial lobby load")?;
    let state = Arc::new(RwLock::new(state));

    #[cfg(feature = "register")]
    if args.register {
        let r = hurrycurry_server::network::register::Register::new(
            args.server_name.clone(),
            args.listen.port(),
            args.register_uri,
            args.registry_server,
            state.clone(),
            args.register_disable_ip4,
            args.register_disable_ip6,
        );
        tokio::task::spawn(r.register_loop());
    }
    #[cfg(feature = "upnp")]
    if args.upnp {
        tokio::task::spawn(hurrycurry_server::network::upnp::upnp_loop(
            args.listen.port(),
        ));
    }
    #[cfg(feature = "mdns")]
    if args.mdns {
        tokio::task::spawn(hurrycurry_server::network::mdns::mdns_loop(
            args.server_name.clone(),
            args.listen,
            state.clone(),
        ));
    }

    {
        let state = state.clone();
        spawn(async move {
            #[cfg(not(feature = "cheats"))]
            let mut tick = interval(Duration::from_secs_f32(dt));
            #[cfg(feature = "cheats")]
            let mut tick = interval(Duration::from_secs_f32(dt / args.timescale));
            loop {
                tick.tick().await;
                if let Err(e) = state.write().await.tick_outer(dt) {
                    warn!("Tick failed: {e}");
                }
            }
        });
    }

    for id in (1..).map(ConnectionID) {
        let (sock, addr) = ws_listener.accept().await?;
        sock.set_nodelay(true).context("set socket nodelay")?;
        let sock = BufWriter::new(sock);
        let Ok(mut sock) = tokio_tungstenite::accept_async(sock).await else {
            warn!("Invalid ws handshake");
            continue;
        };
        info!("{id} Client connected ({addr})");

        let state = state.clone();
        let (init, mut broadcast_rx, mut replies_rx) = state.write().await.connect(id).await;

        spawn(async move {
            for p in init {
                if let Err(e) = sock
                    .send(tokio_tungstenite::tungstenite::Message::Text(
                        serde_json::to_string(&p).unwrap().into(),
                    ))
                    .await
                {
                    warn!("{id} WebSocket error when sending initial packets: {e}");
                    return;
                }
            }
            debug!("{id} client has caught up");
            loop {
                tokio::select! {
                    p = replies_rx.recv() => match p {
                        Some(packet) => {
                            if send_packet(id, &mut sock, packet).await { break; };
                        },
                        None => {
                            info!("{id} Server closed the connection");
                            break;
                        }
                    },
                    p = broadcast_rx.recv() => match p {
                        Ok(Some(packet)) => {
                            if send_packet(id, &mut sock, packet).await { break; };
                        },
                        Ok(None) => {
                            let _ = sock.get_mut().flush().await;
                        }
                        Err(_) => {
                            warn!("{id} Broadcast packet channel overflowed");
                            state.write().await.disconnect(id, Some(trm!("s.disconnect_reason.channel_overflow")));
                        }
                    },
                    Some(Ok(message)) = sock.next() => {
                        let packet = match message {
                            Message::Text(line) if line.len() < 8196 => match serde_json::from_str(&line) {
                                Ok(p) => p,
                                Err(e) => {
                                    warn!("{id} Invalid packet: {e}");
                                    state.write().await.disconnect(id, Some(trm!("s.disconnect_reason.invalid_packet", s = e.to_string())));
                                    break;
                                }
                            },
                            Message::Binary(_packet) => continue,
                            Message::Close(_) => {
                                info!("{id} Client closed the connection");
                                break
                            },
                            _ => continue,
                        };

                        if matches!(
                            packet,
                            PacketS::Movement { .. } | PacketS::ReplayTick { .. } | PacketS::Keepalive | PacketS::Debug(_)
                        ) {
                            trace!("{id} <- {packet:?}");
                        } else {
                            debug!("{id} <- {packet:?}");
                        }
                        let packet_out = match state.write().await.packet_in_outer(id, packet) {
                            Ok(packets) => packets,
                            Err(e) => {
                                warn!("{id} Packet error: {e}");
                                vec![PacketC::ServerMessage {
                                    message: e.into(),
                                    error: true,
                                }]
                            }
                        };
                        for packet in packet_out {
                            if send_packet(id, &mut sock, packet).await { break; };
                            let _ = sock.get_mut().flush().await;
                        }
                   }
                };
            }
            while let Ok(packet) = replies_rx.try_recv() {
                if send_packet(id, &mut sock, packet).await {
                    break;
                };
            }
            state.write().await.disconnect(id, None);
            sleep(Duration::from_millis(100)).await; // avoids potential godot bug where disconnect packets are lost
        });
    }
    Ok(())
}

async fn send_packet(
    id: ConnectionID,
    sock: &mut WebSocketStream<BufWriter<TcpStream>>,
    packet: PacketC,
) -> bool {
    let message = Message::Text(serde_json::to_string(&packet).unwrap().into());
    if let Err(e) = sock.send(message).await {
        warn!("{id} WebSocket error: {e}");
        true
    } else {
        false
    }
}
