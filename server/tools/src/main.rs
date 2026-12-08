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

pub mod diagram_dot;
pub mod graph;
pub mod graph_summary;
// pub mod map_linter;

use crate::{
    diagram_dot::{diagram_dot, diagram_dot_svg},
    graph::graph,
    graph_summary::graph_summary,
};
use anyhow::Result;
use clap::Parser;
use hurrycurry_data::{
    book::{diagram_layout::diagram_layout, recipe_diagram::recipe_diagram},
    build_gamedata, map_list,
};
use hurrycurry_protocol::GameConfig;
use std::collections::HashSet;

#[derive(Parser)]
enum Action {
    Graph,
    GraphSummary,
    GraphSingle {
        out: String,
        #[arg(short)]
        dot_out: bool,
    },
    MapDemands {
        map: String,
    },
    AllItems,
    MapItems {
        map: String,
    },
    AllTiles,
    MapTiles {
        map: String,
    },
    CheckMap {
        map: String,
    },
}

fn main() -> Result<()> {
    env_logger::init_from_env("LOG");
    let action = Action::parse();

    match action {
        Action::Graph => graph()?,
        Action::GraphSummary => graph_summary()?,
        Action::GraphSingle { out, dot_out } => {
            let (data, serverdata) =
                build_gamedata("data".as_ref(), &GameConfig::new_map("5star"), true)?;
            let out = data.get_item_by_name(&out).unwrap();
            let mut diagram = recipe_diagram(&data, &serverdata, &[out])?;
            let out = if dot_out {
                diagram_dot(&data, &diagram, false)?
            } else {
                diagram_layout(&mut diagram)?;
                diagram_dot_svg(&data, &diagram)?
            };
            println!("{out}");
        }
        Action::MapDemands { map } => {
            let (data, _) = build_gamedata("data".as_ref(), &GameConfig::new_map(&map), true)?;
            for demand in &data.demands {
                println!("{}", data.item_name(demand.input))
            }
        }
        Action::MapItems { map } => {
            let (data, _) = build_gamedata("data".as_ref(), &GameConfig::new_map(&map), false)?;
            for name in &data.item_names {
                println!("{name}")
            }
        }
        Action::MapTiles { map } => {
            let (data, _) = build_gamedata("data".as_ref(), &GameConfig::new_map(&map), false)?;
            for name in &data.tile_names {
                println!("{name}")
            }
        }
        Action::CheckMap { map: _ } => {}
        Action::AllItems => {
            let mut items = HashSet::new();
            for map in map_list("data".as_ref())? {
                let (data, _) = build_gamedata("data".as_ref(), &GameConfig::new_map(&map), false)?;
                items.extend(data.item_names);
            }
            for n in items {
                println!("{n}")
            }
        }
        Action::AllTiles => {
            let mut tiles = HashSet::new();
            for map in map_list("data".as_ref())? {
                let (data, _) = build_gamedata("data".as_ref(), &GameConfig::new_map(&map), false)?;
                tiles.extend(data.tile_names);
            }
            for n in tiles {
                println!("{n}")
            }
        }
    }
    Ok(())
}
