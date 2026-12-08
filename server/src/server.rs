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
    ConnectionID,
    entity::{Entities, construct_entity},
    scoreboard::{GameConfigScoreboardCheckExt, ScoreboardStore},
    vote::VoteState,
};
use anyhow::{Context, Result};
use chrono::{SecondsFormat, Utc};
use hurrycurry_game_sim::{
    GameSim, GameSimT,
    core::protocol::{
        GameConfig, ItemLocation, PacketC, PacketS, PlayerClass, PlayerID, Serverdata, VoteSubject,
    },
    data::{build_gamedata, load_map_metadata},
};
use hurrycurry_locale::{
    GLOBAL_LOCALE, TrError,
    message::{COLORED, MessageDisplayExt},
    tre, trm,
};
use hurrycurry_replay::recorder::Recorder;
use log::{error, info, warn};
use rand::random;
use std::{
    collections::{HashMap, HashSet, VecDeque},
    fs::File,
    io::Write,
    path::PathBuf,
    sync::Arc,
    time::Duration,
};
use tokio::sync::{broadcast, mpsc};

#[derive(Debug)]
pub struct ConnectionData {
    pub players: HashSet<PlayerID>,
    pub idle: bool,
    pub ready: bool,
    pub keepalive_timer: f32,
    pub replies: mpsc::Sender<PacketC>,
}

pub enum AnnounceState {
    Queued,
    Running(f32),
    Done,
}

pub struct ServerConfig {
    pub inactivity_timeout: f32,
    pub vote_initiate_cooldown: f32,
    pub vote_timeout: f32,
    pub skip_voting: bool,
    pub lobby: String,
    pub data_path: PathBuf,
    pub motd: Option<String>,
    pub name: String,
    pub replay_dir: Option<PathBuf>,
    #[cfg(feature = "cheats")]
    pub timescale: f32,
}

pub struct Server {
    pub config: Arc<ServerConfig>,
    pub change_map: Option<GameConfig>,
    pub tick_perf: (Duration, usize),
    pub broadcast: broadcast::Sender<Option<PacketC>>,
    pub connections: HashMap<ConnectionID, ConnectionData>,
    pub paused: bool,
    pub announce_state: AnnounceState,

    pub vote_state: VoteState,
    pub data: Box<Serverdata>,
    pub score_changed: bool,
    pub packet_loopback: VecDeque<PacketS>,
    pub player_inactivity_timers: HashMap<PlayerID, f32>,
    pub packet_out: VecDeque<PacketC>,
    pub scoreboard: ScoreboardStore,

    pub entities: Option<Entities>,

    pub game: Recorder<GameSim>,
}

impl Server {
    pub fn new(config: ServerConfig, tx: broadcast::Sender<Option<PacketC>>) -> Result<Self> {
        let config = Arc::new(config);
        Ok(Self {
            data: Box::new(Serverdata {
                bot_algos: vec![
                    "waiter".to_string(),
                    "simple".to_string(),
                    "dishwasher".to_string(),
                    "frank".to_string(),
                ],
                maps: load_map_metadata(&config.data_path).context("map metadata")?,
                motd: config.motd.clone(),
                name: config.name.clone(),
                replay_enabled: config.replay_dir.is_some(),
            }),
            vote_state: VoteState::new(config.clone()),
            config,
            game: Recorder::new(GameSim::default()),
            tick_perf: (Duration::ZERO, 0),
            broadcast: tx,
            announce_state: AnnounceState::Done,
            packet_out: VecDeque::new(),
            connections: HashMap::new(),
            entities: Some(Vec::new()),
            score_changed: false,
            packet_loopback: VecDeque::new(),
            player_inactivity_timers: HashMap::new(),
            scoreboard: ScoreboardStore::load().context("Failed to load scoreboards")?,
            paused: false,
            change_map: None,
        })
    }
}
impl Default for ServerConfig {
    fn default() -> Self {
        Self {
            data_path: "data".into(),
            inactivity_timeout: 60.,
            lobby: "lobby".to_string(),
            name: "A Hurry Curry! Server".to_string(),
            motd: None,
            skip_voting: false,
            vote_initiate_cooldown: 5.,
            replay_dir: None,
            vote_timeout: 20.,
            #[cfg(feature = "cheats")]
            timescale: 1.,
        }
    }
}

impl Server {
    pub fn load(&mut self, config: GameConfig) -> Result<(), TrError> {
        if self.game.core().data.metadata.name == config.map {
            info!("Reloading map {:?}", config.map);
        } else {
            info!("Changing map to {:?}", config.map);
        }
        let seed = random::<u64>();
        let (mut gamedata, priv_gamedata) =
            build_gamedata(&self.config.data_path, &config, true)
                .map_err(|m| tre!("s.error.map_load", s = format!("{m:#}")))?;
        gamedata.is_lobby = gamedata.metadata.name == self.config.lobby;

        let players = self
            .game
            .core()
            .players
            .iter()
            .filter(|(_, p)| p.class == PlayerClass::Chef)
            .map(|(id, p)| (*id, (p.name.to_owned(), p.character, p.class)))
            .collect::<HashMap<_, _>>();

        let mut ents = self.entities.take().unwrap();
        for mut e in ents.drain(..) {
            e.destructor(self);
        }
        self.entities = Some(ents);

        let entity_decls = priv_gamedata.entity_decls.clone();

        self.game.unload();

        let mut temp = VecDeque::new();
        self.game.read_events(&mut temp);
        temp.iter_mut().for_each(|p| match p {
            PacketC::RemovePlayer { id, transfer } if players.contains_key(id) => *transfer = true,
            _ => (),
        });
        self.packet_out.extend(temp);

        self.game = Recorder::new(GameSim::default());
        self.game.load(config, gamedata, priv_gamedata, seed);

        for (id, (name, character, class)) in players {
            self.game.handle_packet_s(
                PacketS::Join {
                    name,
                    character,
                    class,
                    id: Some(id),
                    position: None,
                },
                &mut Vec::new(),
            )?;
        }
        self.game.read_events(&mut self.packet_out);

        for ed in entity_decls {
            self.entities
                .as_mut()
                .unwrap()
                .extend(construct_entity(&ed));
        }
        if !self.game.core().config.is_valid_for_scoreboard() {
            self.packet_out.push_back(PacketC::ServerMessage {
                message: trm!("s.custom_game_warn"),
                error: false,
            });
        }

        let mut ents = self.entities.take().unwrap();
        for e in &mut ents {
            e.constructor(self);
        }
        self.entities = Some(ents);

        self.connections.values_mut().for_each(|c| c.ready = false);
        self.announce_state = if self.game.core().data.is_lobby {
            AnnounceState::Done
        } else {
            AnnounceState::Queued
        };
        #[cfg(feature = "cheats")]
        {
            self.announce_state = AnnounceState::Done;
        }
        self.update_paused();
        Ok(())
    }

    pub fn packet_in(
        &mut self,
        replies: &mut Vec<PacketC>,
        packet: PacketS,
    ) -> Result<(), TrError> {
        match packet {
            ref p @ PacketS::Join {
                ref name,
                ref class,
                ..
            } => {
                if name.chars().count() > 32 || name.len() > 64 {
                    return Err(tre!(
                        "s.error.username_length_limit",
                        s = "32".to_string(),
                        s = "64".to_string()
                    ));
                }
                if name.len() < 1 {
                    return Err(tre!("s.error.username_length_min", s = "1".to_string()));
                }
                if self.game.core().players.len() > 64 {
                    return Err(tre!("s.error.too_many_players"));
                }

                self.game.handle_packet_s(p.clone(), replies)?;
                if let Some(j) = replies.first()
                    && let PacketC::Joined { id } = j
                {
                    info!("{id} joined");
                    if *class == PlayerClass::Chef {
                        self.vote_state.join(*id);
                    }
                }
            }
            p @ PacketS::Leave { player } => {
                info!("{player} left");
                self.game.handle_packet_s(p, replies)?;
                self.player_inactivity_timers.remove(&player);
                self.vote_state.leave(player);
            }
            p @ PacketS::Effect { .. } => {
                self.game.handle_packet_s(p, replies)?;
            }
            p @ PacketS::Movement { .. } => {
                self.game.handle_packet_s(p, replies)?;
            }
            p @ PacketS::Interact { target, player, .. } => {
                let mut entity_handled = false;

                let mut ents = self.entities.take().unwrap();
                for e in &mut ents {
                    if e.interact(self, replies, target, player)? {
                        // multiple entities might handle this in case of a button tutorial
                        entity_handled = true;
                    }
                }
                self.entities = Some(ents);
                if entity_handled {
                    return Ok(());
                }

                self.game.handle_packet_s(p, replies)?;
            }
            ref p @ PacketS::Communicate {
                ref message,
                ref player,
                ..
            } => {
                let Some(player_data) = self.game.core().players.get(player) else {
                    return Ok(());
                };
                if let Some(message) = &message {
                    let body = message.display(&GLOBAL_LOCALE, &self.game.core().data, &COLORED);
                    if !player_data.name.is_empty() {
                        info!("[{player} {:?}] {body}", player_data.name);
                    } else {
                        info!("[{player}] {body}",);
                    }
                }
                self.game.handle_packet_s(p.clone(), replies)?;
            }
            PacketS::ReplayTick { .. } => return Err(tre!("s.error.packet_not_supported")),
            PacketS::ApplyScore(_) | PacketS::ReplaceHand { .. } => {
                return Err(tre!("s.error.packet_not_supported"));
            }
            PacketS::Idle { .. } | PacketS::Ready | PacketS::Keepalive => (),
            PacketS::Debug(d) => self.packet_out.push_back(PacketC::Debug(d)),
            p @ PacketS::CastVote { .. } => self.vote_state.packet_in(p)?,
            p @ PacketS::InitiateVote { .. } => self.vote_state.packet_in(p)?,
        }
        Ok(())
    }

    pub fn tick_auto_release(&mut self) {
        let mut players_auto_release = Vec::new();
        for (pid, player) in &self.game.core().players {
            if let Some((loc, hand)) = player.interacting {
                match loc {
                    ItemLocation::Tile(pos) => {
                        if let Some(tile) = self.game.core().tiles.get(&pos)
                            && let Some(item) = &tile.item
                            && let Some(involvement) = &item.active
                            && involvement.position >= 1.
                        {
                            players_auto_release.push((*pid, hand));
                        }
                    }
                    ItemLocation::Player(_pid, _hand) => {
                        // TODO
                    }
                }
            }
        }
        for (player, hand) in players_auto_release.drain(..) {
            let _ = self.packet_in(
                &mut vec![],
                PacketS::Interact {
                    target: None,
                    player,
                    hand,
                },
            );
        }
    }

    /// Returns Some(config) if the game should end
    pub fn tick(&mut self, dt: f32) {
        self.tick_auto_release();
        self.game.tick(dt);
        self.game.read_events(&mut self.packet_out);
        self.tick_entities(dt);
        self.tick_vote(dt);
        self.tick_finish_game();
    }

    fn tick_finish_game(&mut self) {
        if self.game.is_finished() {
            if let Some(replay) = self.game.finish_recording()
                && let Some(path) = &self.config.replay_dir
            {
                let time = Utc::now().to_rfc3339_opts(SecondsFormat::Secs, true);
                let map = &self.game.core().config.map;
                let path = path.join(format!("{time}-{map}.hccr"));
                match File::create(path) {
                    Ok(mut f) => {
                        if let Err(e) = f.write_all(&replay) {
                            error!("Error writing replay: {e}")
                        }
                    }
                    Err(e) => {
                        error!("Error writing replay: {e}")
                    }
                }
            }

            self.scoreboard.insert(
                &self.game.core().config,
                self.game
                    .core()
                    .players
                    .values()
                    .filter(|m| m.class == PlayerClass::Chef)
                    .map(|m| m.name.clone())
                    .collect(),
                self.game.core().score.clone(),
            );
            self.change_map = Some(GameConfig {
                map: self.config.lobby.to_string(),
                ..Default::default()
            });
        }
    }
    fn tick_vote(&mut self, dt: f32) {
        self.vote_state.tick(dt);
        if let Some(subject) = self.vote_state.ratified.take() {
            match subject {
                VoteSubject::StartGame { config } => self.change_map = Some(config),
                VoteSubject::EndGame => {
                    self.change_map = Some(GameConfig {
                        map: self.config.lobby.to_owned(),
                        ..Default::default()
                    });
                }
                VoteSubject::RestartGame => {
                    self.change_map = Some(GameConfig {
                        map: self.game.core().data.metadata.name.to_owned(),
                        ..Default::default()
                    });
                }
            }
        }
    }
    fn tick_entities(&mut self, dt: f32) {
        let mut ents = self.entities.take().unwrap();
        for entity in &mut ents {
            if let Err(e) = entity.tick(self, dt) {
                warn!("Entity tick failed: {e}")
            }
        }
        ents.retain_mut(|e| {
            if e.finished() {
                e.destructor(self);
                false
            } else {
                true
            }
        });
        while let Some(p) = self.packet_loopback.pop_front() {
            if let Err(e) = self.packet_in(&mut vec![], p) {
                warn!("Loopback packet errored: {e}");
            }
        }
        self.entities = Some(ents);
    }

    pub fn count_spectators(&self) -> usize {
        self.connections
            .values()
            .filter(|c| c.players.is_empty())
            .count()
    }

    pub fn count_chefs(&self) -> usize {
        self.game
            .core()
            .players
            .values()
            .map(|p| if p.class == PlayerClass::Chef { 1 } else { 0 })
            .sum()
    }
}
