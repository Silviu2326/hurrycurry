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

use anyhow::{Context, Result, anyhow, bail};
use chrono::{SecondsFormat, Utc};
use flate2::{Compression, bufread::DeflateDecoder, write::DeflateEncoder};
use hurrycurry_client_net::protocol::{
    self, PacketC,
    replay::{ClientReplayData, ReplayHeader, ReplayType, ServerReplayData},
};
use log::info;
use std::{
    fs::File,
    io::{BufRead, BufReader, Write},
    path::Path,
};

pub fn server_replay_filename(rd: &ServerReplayData) -> String {
    let time = Utc::now().to_rfc3339_opts(SecondsFormat::Secs, true);
    let mut map = "unknown".to_string();
    for (_, p) in &rd.0 {
        if let PacketC::GameData(g) = p {
            map = g.metadata.name.clone();
            break;
        }
    }
    format!("{time}-{map}.hcsr")
}

pub fn write_server_replay(path: &Path, rd: &ServerReplayData) -> Result<()> {
    info!("Writing server replay to {path:?}...");
    let h = ReplayHeader {
        r#type: ReplayType::Server,
        protocol_version: *protocol::VERSION,
        ..Default::default()
    };

    let mut f = File::create(path).context(anyhow!("creating output {path:?}"))?;
    f.write_all(&serde_json::to_vec(&h)?)?;
    f.write_all(b"\n")?;

    let mut enc = DeflateEncoder::new(f, Compression::new(6));
    for p in &rd.0 {
        enc.write_all(&serde_json::to_vec(p)?)?;
        enc.write_all(b"\n")?;
    }
    enc.finish()?;
    info!("\tDone");
    Ok(())
}

pub fn read_replay_header(path: &Path) -> Result<(ReplayHeader, BufReader<File>)> {
    let mut f = BufReader::new(File::open(path).context(anyhow!("opening {path:?}"))?);
    let mut line = String::new();
    f.read_line(&mut line).context("reading header")?;
    let header = serde_json::from_str::<ReplayHeader>(&line).context("parsing header")?;
    if header.protocol_version != *protocol::VERSION {
        bail!(
            "Protocol version mismatch (v{} file vs v{} tool)",
            header.protocol_version,
            *protocol::VERSION
        )
    }
    Ok((header, f))
}

pub fn read_server_replay(path: &Path) -> Result<(ReplayHeader, ServerReplayData)> {
    info!("Reading server replay from {path:?}...");
    let (header, f) = read_replay_header(path)?;
    if header.r#type != ReplayType::Server {
        bail!("Not a server replay ({:?})", header.r#type)
    }
    let dec = BufReader::new(DeflateDecoder::new(f));
    let mut data = ServerReplayData(Vec::new());
    for l in dec.lines() {
        let l = l.context("reading compressed streams")?;
        data.0
            .push(serde_json::from_str(&l).context("parsing packet")?);
    }
    info!("\tDone");
    Ok((header, data))
}
pub fn read_client_replay(path: &Path) -> Result<(ReplayHeader, ClientReplayData)> {
    info!("Reading client replay from {path:?}...");
    let (header, f) = read_replay_header(path)?;
    if header.r#type != ReplayType::Client {
        bail!("Not a client replay ({:?})", header.r#type)
    }
    let dec = BufReader::new(DeflateDecoder::new(f));
    let mut data = ClientReplayData(Vec::new());
    for l in dec.lines() {
        let l = l.context("reading compressed stream")?;
        data.0
            .push(serde_json::from_str(&l).context("parsing packet")?);
    }
    info!("\tDone");
    Ok((header, data))
}
