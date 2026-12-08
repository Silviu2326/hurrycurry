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

pub mod entities;
pub mod interaction;

use crate::entities::{Entities, construct_entity};
use hurrycurry_data::PrivateGamedata;
use hurrycurry_game_core::{
    Game, Item, Player,
    movement::MovementBase,
    protocol::{
        Character, GameConfig, Gamedata, Hand, ItemIndex, ItemLocation, Menu, MessageTimeout,
        PacketC, PacketS, PlayerClass, PlayerID, Score, TileIndex,
        book::Book,
        glam::{IVec2, Vec2},
    },
};
use hurrycurry_locale::{TrError, tre};
use log::warn;
use rand::{RngExt, SeedableRng, rngs::Xoshiro128PlusPlus};
use std::{
    collections::{HashMap, HashSet, VecDeque},
    sync::{Arc, LazyLock},
};

pub use hurrycurry_data as data;
pub use hurrycurry_game_core as core;

pub static VERSION: LazyLock<u32> =
    LazyLock::new(|| env!("CARGO_PKG_VERSION_MAJOR").parse().unwrap());

pub struct GameSim {
    game: Game,
    finished: bool,

    priv_gamedata: Arc<PrivateGamedata>,
    score_changed: bool,
    events: VecDeque<PacketC>,
    map_changes: HashSet<IVec2>,
    last_movement_update: HashMap<PlayerID, f32>,
    rng: Xoshiro128PlusPlus,

    entities: Option<Entities>,
}

impl Default for GameSim {
    fn default() -> Self {
        Self {
            finished: false,
            game: Default::default(),
            score_changed: false,
            events: Default::default(),
            priv_gamedata: PrivateGamedata::default().into(),
            map_changes: Default::default(),
            last_movement_update: Default::default(),
            entities: Some(Entities::new()),
            rng: Xoshiro128PlusPlus::seed_from_u64(0),
        }
    }
}

pub trait GameSimT: Send + Sync + 'static {
    fn core(&self) -> &Game;
    fn read_events(&mut self, out: &mut VecDeque<PacketC>);
    fn book(&self) -> &Book;
    fn is_finished(&self) -> bool;
    fn handle_packet_s(
        &mut self,
        packet: PacketS,
        replies: &mut Vec<PacketC>,
    ) -> Result<(), TrError>;
    fn unload(&mut self);
    fn load(
        &mut self,
        config: GameConfig,
        gamedata: Gamedata,
        priv_gamedata: PrivateGamedata,
        seed: u64,
    );
    fn tick(&mut self, dt: f32);
    fn sim_mut(&mut self) -> &mut GameSim;
}

impl GameSimT for GameSim {
    fn sim_mut(&mut self) -> &mut GameSim {
        self
    }
    #[inline]
    fn core(&self) -> &Game {
        &self.game
    }

    fn read_events(&mut self, out: &mut VecDeque<PacketC>) {
        out.extend(self.events.drain(..));
    }

    fn book(&self) -> &Book {
        &self.priv_gamedata.book
    }

    fn is_finished(&self) -> bool {
        self.finished
    }

    fn handle_packet_s(
        &mut self,
        packet: PacketS,
        replies: &mut Vec<PacketC>,
    ) -> Result<(), TrError> {
        match packet {
            PacketS::Join {
                name,
                character,
                class,
                id,
                position,
            } => {
                let player = id.unwrap_or_else(|| self.game.get_unused_player_id());
                self.join_player(player, name, character, class, position);
                replies.push(PacketC::Joined { id: player })
            }
            PacketS::Leave { player } => {
                let p = self
                    .game
                    .players
                    .remove(&player)
                    .ok_or_else(|| tre!("s.error.no_player"))?;
                self.last_movement_update.remove(&player);
                self.game.players_spatial_index.remove_entry(player);
                for (hand, item) in p.items.into_iter().enumerate() {
                    if let Some(item) = item {
                        self.game
                            .item_locations_index
                            .remove(&ItemLocation::Player(player, Hand(hand)));
                        let pos = p.movement.position.floor().as_ivec2();
                        if let Some(tile) = self.game.tiles.get_mut(&pos)
                            && tile.item.is_none()
                        {
                            self.set_item(ItemLocation::Tile(pos), Some(item.kind));
                        }
                    }
                }
                self.events.push_back(PacketC::RemovePlayer {
                    id: player,
                    transfer: false,
                });
            }
            PacketS::Movement {
                player,
                dir,
                boost,
                pos,
            } => {
                let pd = self
                    .game
                    .players
                    .get_mut(&player)
                    .ok_or(tre!("s.error.no_player"))?;

                if let Some(dir) = dir
                    && dir != pd.movement.input_direction
                {
                    pd.movement_input_changed = true;
                    pd.movement.input_direction = dir;
                }

                if let Some(boost) = boost
                    && boost != pd.movement.input_boost
                {
                    pd.movement_input_changed = true;
                    pd.movement.input_boost = boost;
                }

                if let Some(pos) = pos {
                    let last_position_update =
                        self.last_movement_update.entry(player).or_insert(0.);
                    let dt = last_position_update.min(1.);
                    *last_position_update = 0.;
                    let diff = pos - pd.movement.position;
                    pd.movement.position += diff.clamp_length_max(dt.min(0.2));
                    if diff.length() > 1. {
                        pd.movement_must_sync = true;
                    }
                }
            }
            PacketS::Interact {
                player,
                hand,
                target,
            } => {
                let pid = player;
                let player = self
                    .game
                    .players
                    .get_mut(&pid)
                    .ok_or(tre!("s.error.no_player"))?;

                let loc = target.map(|p| (p, hand));

                let ((loc, hand), edge) = match (loc, player.interacting) {
                    (None, None) => return Ok(()), // this is silent because of auto release
                    (None, Some(t)) => (t, false),
                    (Some(t), None) => (t, true),
                    (Some(_), Some(_)) => return Err(tre!("s.error.already_interacting")),
                };

                let pos = match loc {
                    ItemLocation::Tile(pos) => pos.as_vec2() + Vec2::splat(0.5),
                    ItemLocation::Player(p, _) => {
                        self.game
                            .players
                            .get(&p)
                            .ok_or_else(|| tre!("s.error.no_player"))?
                            .movement
                            .position
                    }
                };

                let player = self
                    .game
                    .players
                    .get_mut(&pid)
                    .ok_or(tre!("s.error.no_player"))?;

                if edge && pos.distance(player.movement.position) > 2. {
                    return Err(tre!("s.error.interacting_too_far"));
                }

                player.interacting = if edge { Some((loc, hand)) } else { None };
                self.interact(loc, ItemLocation::Player(pid, hand), edge)?;
            }
            PacketS::Communicate {
                message,
                timeout,
                player,
                pin,
            } => {
                let Some(player_data) = self.game.players.get_mut(&player) else {
                    return Ok(());
                };
                let pin = pin.unwrap_or(false);
                let timeout = if let Some(timeout) = timeout {
                    let mut timeout = MessageTimeout {
                        initial: timeout,
                        remaining: timeout,
                        pinned: pin,
                    };
                    if let Some((_, t)) = &player_data.communicate_persist {
                        timeout.initial = t.initial;
                    };
                    player_data.communicate_persist = message.clone().map(|m| (m, timeout));
                    Some(timeout)
                } else {
                    None
                };
                self.events.push_back(PacketC::Communicate {
                    player,
                    message,
                    timeout,
                });
            }
            PacketS::Effect { effect, location } => {
                self.events.push_back(PacketC::Effect { effect, location });
            }
            PacketS::ReplaceHand { item, player, hand } => {
                let pdata = self.game.players.get_mut(&player).ok_or(tre!(""))?;
                if let Some(slot) = pdata.items.get_mut(hand.0) {
                    *slot = item.map(|i| Item {
                        kind: i,
                        active: None,
                    });
                }
                self.events.push_back(PacketC::SetItem {
                    location: ItemLocation::Player(player, hand),
                    item,
                })
            }
            PacketS::ApplyScore(score) => {
                self.game.score.demands_completed += score.demands_completed;
                self.game.score.demands_failed += score.demands_failed;
                self.game.score.points += score.points;
                self.score_changed = true;
            }
            PacketS::Debug(d) => self.events.push_back(PacketC::Debug(d)),
            _ => (),
        }
        Ok(())
    }

    fn unload(&mut self) {
        self.events.push_back(PacketC::SetIngame { state: false });

        let mut ents = self.entities.take().unwrap();
        for e in &mut ents {
            e.destructor(self);
        }
        self.entities = Some(ents);

        self.game.unload(&mut self.events);
    }
    fn load(
        &mut self,
        config: GameConfig,
        gamedata: Gamedata,
        priv_gamedata: PrivateGamedata,
        seed: u64,
    ) {
        self.game.config = config;
        self.game.data = gamedata.into();
        self.game.data_index.update(&self.game.data);
        self.game.score = Score {
            time_remaining: priv_gamedata.timer,
            ..Default::default()
        };
        self.priv_gamedata = priv_gamedata.into();
        self.rng = Xoshiro128PlusPlus::seed_from_u64(seed);

        self.events.push_back(PacketC::GameData({
            let mut k = self.game.data.as_ref().to_owned();
            k.recipes.clear();
            k.demands.clear();
            Box::new(k)
        }));
        for (pos, (parts, _)) in self.priv_gamedata.initial_map.clone() {
            self.set_tile(pos, parts.to_vec());
        }
        self.flush_map();
        for (pos, (_, item)) in self.priv_gamedata.initial_map.clone() {
            if item.is_some() {
                self.set_item(ItemLocation::Tile(pos), item);
            }
        }

        let mut ents = Vec::new();
        for ed in &self.priv_gamedata.entity_decls {
            ents.extend(construct_entity(ed));
        }
        for e in &mut ents {
            e.constructor(self);
        }
        self.entities = Some(ents);

        self.events
            .push_back(PacketC::Score(self.game.score.clone()));
        self.events.push_back(PacketC::SetIngame { state: true });
    }

    fn tick(&mut self, dt: f32) {
        self.tick_entities(dt);
        self.tick_messages(dt);
        self.tick_items(dt);
        self.tick_player_movement(dt);
        self.tick_score(dt);
        self.flush_map();
    }
}
impl GameSim {
    fn flush_map(&mut self) {
        if !self.map_changes.is_empty() {
            self.events.push_back(PacketC::UpdateMap {
                changes: self
                    .map_changes
                    .drain()
                    .map(|p| (p, self.game.tiles[&p].parts.clone()))
                    .collect(),
            });
        }
    }

    fn tick_entities(&mut self, dt: f32) {
        let mut es = self.entities.take().unwrap();
        for e in &mut es {
            e.tick(self, dt);
        }
        self.entities = Some(es);
    }

    fn tick_score(&mut self, dt: f32) {
        if self.score_changed {
            self.score_changed = false;
            self.events
                .push_back(PacketC::Score(self.game.score.clone()));
        }
        if !self.game.data.is_lobby {
            self.game.score.time_remaining -= dt;
        }
        if self.game.score.time_remaining < 0. {
            let relative_score =
                (self.game.score.points * 100) / self.priv_gamedata.score_baseline.max(1);
            self.game.score.stars = match relative_score {
                100.. => 3,
                70.. => 2,
                40.. => 1,
                _ => 0,
            };
            self.events
                .push_back(PacketC::Menu(Menu::Score(self.game.score.clone())));
            self.finished = true
        }
    }

    fn tick_player_movement(&mut self, dt: f32) {
        self.last_movement_update
            .values_mut()
            .for_each(|v| *v += dt);

        for (&pid, player) in &mut self.game.players {
            player.movement.update(&self.game.walkable, dt);

            self.game
                .players_spatial_index
                .update_entry(pid, player.movement.position);
        }

        self.game.players_spatial_index.all(|p1, pos1| {
            self.game
                .players_spatial_index
                .query(pos1, 2., |p2, _pos2| {
                    if p1 != p2
                        && let [Some(a), Some(b)] = self.game.players.get_disjoint_mut([&p1, &p2])
                        && a.movement.collide(&mut b.movement, dt)
                    {
                        a.movement_input_changed = true;
                    }
                })
        });

        for (&pid, player) in &mut self.game.players {
            if player.movement_input_changed || player.movement_must_sync {
                player.movement_input_changed = false;
                self.events.push_back(
                    player
                        .movement
                        .movement_packet_c(pid, player.movement_must_sync),
                );
                player.movement_must_sync = false;
            }
        }
    }
    fn tick_items(&mut self, dt: f32) {
        for loc in self.game.item_locations_index.clone() {
            if let Err(e) = self.tick_slot(loc, dt) {
                warn!("Slot tick failed: {}", e);
            }
        }
    }
    fn tick_messages(&mut self, dt: f32) {
        for player in self.game.players.values_mut() {
            if let Some((_, timeout)) = &mut player.communicate_persist {
                timeout.remaining -= dt;
                if timeout.remaining < 0. {
                    player.communicate_persist = None;
                }
            }
        }
    }
}

impl GameSim {
    fn join_player(
        &mut self,
        id: PlayerID,
        name: String,
        character: Character,
        class: PlayerClass,
        custom_position: Option<Vec2>,
    ) {
        let spawn_offset = Vec2::new(self.rng.random::<f32>(), self.rng.random::<f32>()) - 0.5;
        let position = custom_position.unwrap_or(match class {
            PlayerClass::Customer => self
                .priv_gamedata
                .customer_spawn
                .unwrap_or(self.priv_gamedata.chef_spawn),
            PlayerClass::Bot | PlayerClass::Chef => self.priv_gamedata.chef_spawn,
        }) + spawn_offset;
        self.game.players.insert(
            id,
            Player {
                items: (0..self.game.data.hand_count).map(|_| None).collect(),
                character,
                class,
                communicate_persist: None,
                interacting: None,
                name: name.clone(),
                movement: MovementBase::new(position),
                movement_input_changed: false,
                movement_must_sync: false,
            },
        );
        self.game.score.players = self.game.score.players.max(self.count_chefs());
        self.events.push_back(PacketC::AddPlayer {
            id,
            position,
            class,
            character,
            name,
        });
    }

    pub fn set_tile(&mut self, pos: IVec2, parts: Vec<TileIndex>) {
        self.map_changes.insert(pos);
        self.game.set_tile(pos, parts);
    }
    pub fn add_tile_part(&mut self, pos: IVec2, part: TileIndex) {
        self.map_changes.insert(pos);
        self.game.add_tile_part(pos, part);
    }
    pub fn remove_tile_part(&mut self, pos: IVec2, part: TileIndex) {
        self.map_changes.insert(pos);
        self.game.remove_tile_part(pos, part);
    }
    pub fn set_item(&mut self, loc: ItemLocation, kind: Option<ItemIndex>) {
        self.game.set_item(loc, kind);
        self.events.push_back(PacketC::SetItem {
            location: loc,
            item: kind,
        });
    }
    pub fn move_item(&mut self, from: IVec2, to: IVec2) -> bool {
        if self.game.move_item(from, to) {
            self.events.push_back(PacketC::MoveItem {
                from: ItemLocation::Tile(from),
                to: ItemLocation::Tile(to),
            });
            true
        } else {
            false
        }
    }
    pub fn count_chefs(&self) -> usize {
        self.game
            .players
            .values()
            .map(|p| if p.class == PlayerClass::Chef { 1 } else { 0 })
            .sum()
    }
}

#[cfg(test)]
mod test {
    use crate::{GameSim, GameSimT};
    use hurrycurry_data::build_gamedata;
    use hurrycurry_game_core::protocol::GameConfig;
    use rand::RngExt;

    #[test]
    fn full_game() {
        let config = GameConfig {
            map: "junior".to_owned(),
            timer: Some(10.),
            ..Default::default()
        };
        let (gamedata, priv_gamedata) =
            build_gamedata("../../data".as_ref(), &config, false).unwrap();
        let mut game = GameSim::default();
        game.load(config, gamedata, priv_gamedata, 0);
        while !game.is_finished() {
            game.tick(0.02);
        }
    }

    #[test]
    fn deterministic_full_game_with_bots() {
        let config = GameConfig {
            map: "junior".to_string(),
            bots: vec![
                "simple".to_owned(),
                "dishwaser".to_owned(),
                "waiter".to_owned(),
            ],
            timer: Some(90.),
            ..Default::default()
        };
        let mut out = [(); 2].map(|()| {
            let (gamedata, priv_gamedata) =
                build_gamedata("../../data".as_ref(), &config, false).unwrap();
            let mut game = GameSim::default();
            game.load(config.clone(), gamedata, priv_gamedata, 0);
            while !game.is_finished() {
                game.tick(0.02);
            }
            game
        });
        assert_eq!(
            out[0].core().score.points,
            out[1].core().score.points,
            "not deterministic"
        );
        assert_eq!(
            out[0].rng.random::<u64>(),
            out[1].rng.random::<u64>(),
            "not deterministic"
        );
    }
}
