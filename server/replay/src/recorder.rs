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

use flate2::{Compression, write::DeflateEncoder};
use humansize::{DECIMAL, SizeFormatter};
use hurrycurry_game_sim::{
    GameSim, GameSimT,
    core::{
        Game,
        protocol::{
            self, GameConfig, Gamedata, PacketC, PacketS,
            book::Book,
            replay::{ReplayHeader, ReplayType},
        },
    },
    data::PrivateGamedata,
};
use hurrycurry_locale::{Message, TrError};
use log::{info, warn};
use std::{collections::VecDeque, io::Write};

pub struct Recorder<T> {
    inner: T,
    time: f32,
    seed: u64,
    pub recording_data: Option<DeflateEncoder<Vec<u8>>>,
}
impl<T: GameSimT> Recorder<T> {
    pub fn new(inner: T) -> Self {
        Self {
            inner,
            time: 0.,
            recording_data: None,
            seed: 0,
        }
    }
    pub fn start_recording(&mut self) {
        info!("Recording started");
        self.recording_data = Some(DeflateEncoder::new(Vec::new(), Compression::new(6)))
    }
    pub fn finish_recording(&mut self) -> Option<Vec<u8>> {
        let mut rd = self.recording_data.take()?;
        rd.flush().unwrap();
        info!(
            "Recorded {} raw / {} compressed",
            SizeFormatter::new(rd.total_in(), DECIMAL),
            SizeFormatter::new(rd.total_out(), DECIMAL),
        );
        let mut data = rd.finish().unwrap();

        let mut header = serde_json::to_vec(&ReplayHeader {
            sim_version: *hurrycurry_game_sim::VERSION,
            protocol_version: *protocol::VERSION,
            seed: Some(self.seed),
            score: Some(self.inner.core().score.clone()),
            config: Some(self.core().config.clone()),
            r#type: ReplayType::Client,
        })
        .unwrap();

        header.push(b'\n');
        data.splice(0..0, header);

        Some(data)
    }
}
impl<T: GameSimT> GameSimT for Recorder<T> {
    fn sim_mut(&mut self) -> &mut GameSim {
        // TODO invalidate recording
        self.inner.sim_mut()
    }
    #[inline]
    fn core(&self) -> &Game {
        self.inner.core()
    }
    #[inline]
    fn read_events(&mut self, out: &mut VecDeque<PacketC>) {
        self.inner.read_events(out);
    }
    #[inline]
    fn book(&self) -> &Book {
        self.inner.book()
    }
    #[inline]
    fn is_finished(&self) -> bool {
        self.inner.is_finished()
    }
    #[inline]
    fn handle_packet_s(
        &mut self,
        packet: PacketS,
        replies: &mut Vec<PacketC>,
    ) -> Result<(), TrError> {
        if let Some(rd) = &mut self.recording_data
            && !exclude_packet(&packet)
        {
            rd.write_all(&serde_json::to_vec(&(self.time, &packet)).unwrap())
                .unwrap();
            rd.write_all(b"\n").unwrap();
            if rd.total_out() > 10_000_000 {
                warn!("Recording aborted because output was too large");
                self.recording_data = None;
            }
        }
        self.inner.handle_packet_s(packet, replies)
    }
    #[inline]
    fn unload(&mut self) {
        self.inner.unload();
    }
    #[inline]
    fn load(
        &mut self,
        config: GameConfig,
        gamedata: Gamedata,
        priv_gamedata: PrivateGamedata,
        seed: u64,
    ) {
        if !gamedata.is_lobby {
            self.seed = seed;
            self.start_recording();
        }
        self.inner.load(config, gamedata, priv_gamedata, seed);
    }
    #[inline]
    fn tick(&mut self, dt: f32) {
        self.time += dt;
        self.inner.tick(dt);
    }
}

fn exclude_packet(packet: &PacketS) -> bool {
    matches!(
        packet,
        PacketS::Communicate {
            message: Some(Message::Text(_)),
            ..
        }
    )
}
