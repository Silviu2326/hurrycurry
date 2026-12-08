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

use anyhow::{Result, bail};
use log::{info, warn};
use std::{env::var, path::PathBuf, str::FromStr};

pub fn find_data_path() -> Result<PathBuf> {
    let mut test_order = Vec::new();

    if let Ok(path) = var("HURRYCURRY_DATA_PATH") {
        test_order.push(path);
    }

    if let Some(path) = option_env!("HURRYCURRY_DATA_PATH") {
        test_order.push(path.to_owned());
    }

    #[cfg(debug_assertions)]
    test_order.push("data".to_string());

    #[cfg(windows)]
    match read_windows_reg_datadir() {
        Ok(path) => test_order.push(path),
        Err(e) => warn!("Cannot read datadir from windows registry: {e}"),
    };

    #[cfg(not(windows))]
    test_order.extend([
        "/usr/local/share/hurrycurry/data".to_string(),
        "/usr/share/hurrycurry/data".to_string(),
        "/opt/hurrycurry/data".to_string(),
    ]);

    let Some(d) = test_order
        .iter()
        .find(|p| PathBuf::from_str(p).unwrap().join("index.yaml").exists())
    else {
        warn!("The following paths were tested without success: {test_order:#?}",);
        bail!("Could not find the data directory. Use the --data-dir option to specify a path.");
    };

    info!("Selected data dir {d:?}");
    Ok(PathBuf::from_str(d)?)
}

#[cfg(windows)]
fn read_windows_reg_datadir() -> Result<String> {
    use anyhow::Context;
    Ok(windows_registry::CURRENT_USER
        .open("Software\\Hurry Curry!")
        .context("HKCU\\Hurry Curry!")?
        .get_string("datadir")
        .context("datadir subkey")?)
}
