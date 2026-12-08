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

use crate::{GameConfig, PacketC, PacketS, Score};
use serde::{Deserialize, Serialize};

#[derive(Debug, Default, Clone, Serialize, Deserialize)]
pub struct ReplayHeader {
    pub sim_version: u32,
    pub protocol_version: u32,
    pub seed: Option<u64>,
    pub score: Option<Score>,
    pub config: Option<GameConfig>,
    pub r#type: ReplayType,
}

#[derive(Debug, Default, Clone, Serialize, Deserialize, PartialEq, Eq)]
#[serde(rename_all = "snake_case")]
pub enum ReplayType {
    #[default]
    Server,
    Client,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(transparent)]
pub struct ServerReplayData(pub Vec<(f32, PacketC)>);

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(transparent)]
pub struct ClientReplayData(pub Vec<(f32, PacketS)>);
