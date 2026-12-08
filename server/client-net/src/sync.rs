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
use hurrycurry_protocol::{PacketC, PacketS};
use log::{debug, info};
use serde::{Serialize, de::DeserializeOwned};
use std::{fmt::Debug, marker::PhantomData, net::TcpStream};
use tungstenite::{
    Message, WebSocket,
    client::{IntoClientRequest, uri_mode},
    client_tls_with_config,
    handshake::client::Request,
    stream::{MaybeTlsStream, Mode},
    util::NonBlockingError,
};

pub struct Connection<S, R> {
    sock: WebSocket<MaybeTlsStream<TcpStream>>,
    _send: PhantomData<S>,
    _recv: PhantomData<R>,
}

impl Connection<PacketS, PacketC> {
    pub fn connect(addr: &str) -> Result<Self> {
        let (parts, _) = addr.into_client_request()?.into_parts();
        let mut builder = Request::builder()
            .uri(parts.uri.clone().clone())
            .method(parts.method.clone())
            .version(parts.version);
        *builder.headers_mut().unwrap() = parts.headers.clone();
        let request = builder.body(())?;

        let host = request.uri().host().unwrap_or("127.0.0.1");
        let host = if host.starts_with('[') {
            &host[1..host.len() - 1]
        } else {
            host
        };
        let port = request
            .uri()
            .port_u16()
            .unwrap_or(match uri_mode(request.uri())? {
                Mode::Plain => 27032,
                Mode::Tls => 443,
            });

        info!("Connecting: host={host:?} port={port}");
        let stream = TcpStream::connect((host, port))?;
        stream.set_nodelay(true)?;

        let (mut sock, _) = client_tls_with_config(request, stream, None, None)?;

        match sock.get_mut() {
            MaybeTlsStream::Plain(s) => s.set_nonblocking(true)?,
            MaybeTlsStream::Rustls(s) => s.sock.set_nonblocking(true)?,
            _ => unreachable!(),
        };

        info!("Handshake complete.");
        Ok(Self {
            sock,
            _recv: PhantomData,
            _send: PhantomData,
        })
    }
}
impl Connection<PacketC, PacketS> {
    pub fn accept(sock: TcpStream) -> Result<Self> {
        sock.set_nodelay(true)?;
        let sock = MaybeTlsStream::Plain(sock);
        let mut sock = tungstenite::accept(sock)?;
        match sock.get_mut() {
            MaybeTlsStream::Plain(s) => s.set_nonblocking(true)?,
            _ => unreachable!(),
        };
        Ok(Self {
            sock,
            _recv: PhantomData,
            _send: PhantomData,
        })
    }
}
impl<S: Serialize + Debug, R: DeserializeOwned + Debug> Connection<S, R> {
    pub fn poll_recv(&mut self) -> Result<Option<Vec<R>>> {
        let mut out = Vec::new();
        loop {
            match self.sock.read() {
                Ok(Message::Text(packet)) => match serde_json::from_str(&packet) {
                    Ok(packet) => {
                        debug!("<- {packet:?}");
                        out.push(packet);
                    }
                    Err(e) => {
                        return Err(e.into());
                    }
                },
                Ok(_) => continue,
                Err(e) => {
                    if let Some(e) = e.into_non_blocking() {
                        // TODO check eof => Ok(None)
                        return Err(e.into());
                    } else {
                        break Ok(Some(out));
                    }
                }
            }
        }
    }
    pub fn send(&mut self, packet: S) -> Result<()> {
        debug!("-> {packet:?}");
        self.sock
            .write(Message::Text(serde_json::to_string(&packet)?.into()))?;
        self.sock.flush()?;
        Ok(())
    }
}
