# v3.1.2 Big Screen <!-- 2026-10-28 -->

- Fixed not being able to hand items to other players
- Fixed interaction checks when multiple hands were used
- Added VSync setting
- Fixed server list not loading on web because of disallowed header
- Fixed misplaced conveyor in duplex map
- Added "show scoreboard" button in map details menu
- Updates for Godot 4.7

# v3.1.1 Big Screen <!-- 2026-04-30 -->

- Fixed editor controls visible and stuck on "testing"
- Fixed text on screen tile not wrapping
- Fixed player count in score also counting customers
- Fixed server replay recording never activating
- Show spectator count in when writing chat messages

# v3.1.0 Big Screen <!-- 2026-04-27 -->

## New Features

- Votes: Starting or ending a game requires a majority vote
- Custom games: When starting a game, the hand count and timer can now be
  adjusted
- New Lobby: There is now cooking equipment in the lobby to practice. Conveyors
  on the sides "eat" your dishes. A big screen shows ongoing votes.
- The map selection sidebar was replaced with a fullscreen popup
- Added new map "Souping"
- Added particle effect when points are gained or lost

## Changes

- Rebalanced points
- Improved UI design
  - Inverted contrast (dark buttons on light background)
  - Larger corner radius
  - Rounded item progress indicators
- Reworked map and tile format:
  - Tile are made of parts to allow combining arbitrary parts (e.g. crate on
    grass)
  - Manually specified tree variants
  - Tile definitions are shared between maps
  - Map metadata is now stored in the map file itself
  - Improvements to many maps where previously impossible tile variants were
    required
- Added tutorials for vote buttons, map selector and trash
- Added export support for "fat" android and macOS
- Bot paths are smoothed
- Bots avoid walking over chairs if possible
- Fixed debug pie logic not disabled when hidden
- Fixed error music restarting on window re-focus
- Fixed in-game book not closable with mouse and not navigable with keyboard
- Fixed inverted points in Anti Curry
- Fixed various bugs causing movement desyncronization
- Improved performance of black/white hole shader
- Mouse cursor is hidden in-game by default
- /start syntax changed; /r available without cheats
- Option to render book with blender cycles
- Protocol version is now a single number
- Server sends spectator count to clients (currently unused)
- Server sends MOTD which is displayed on the screen tiles
- Support interacting with first-person controller
- Translucent customer item bubbles when they obscure a table's item
- Tutorials end instantly without end message
- Very crude modding support by loading Godot PCK at startup
- Replays:
  - Replay files now feature a header and internal compression (deflate)
  - Support for client->server replays
  - Reproducable games via client->server replay

## Removed Features

- Editor redirect in Server
- Lobby overlay (replaced with map selector)
- /bot now only available with cheats

# v3.0.1 Chaos <!-- 2025-11-06 -->

## New Content

- Added Tag minigame (`/start tag`)
- New map "Scattered"

## Changes

- Added swedish translations
- Fixed bugs when helping another player with an active recipe
- AFK players will now be removed automatically
- Connections to the game server now require sending keepalive packets
- Added tile model for conveyors passing through walls
- Nigiri can now be assembled on plates
- Localization support for HTML book
- Fixed double-inserting scoreboard entries
- Improved bots:
  - Bots avoid walking through chairs
  - Bots replan their path immediately if the item on the target tile is moved
  - Bots will boost if stuck for more than 0.5s
  - Fix bug when despawning customers
- Improved maps:
  - Added books to almost all maps
  - Added drinks to Anti Curry
  - Replaced leek with lettuce and replaced flour with bun crate in Sophomore
  - Removed some trees from Bar
  - Added extra pan to Line
  - Move plates next to sinks in Senior

## Removed Features

- Removed _accessible movement_ feature (replaced by stop movement key)
- Removed "Village" map (replaced by Scattered)

# v3.0.0 Chaos <!-- 2025-10-15 -->

## New Content

- New maps:
  - Burgers, Inc.
  - Ring
  - Zigzag (reworked)
  - Senior (reworked)
- New recipes:
  - Fish bun
  - Pizza
  - Noodles
  - French fries
  - Cheese-leek soup
  - Mushroom soup
- New tiles:
  - Rolling board
  - Deep fryer
  - Potato, mushroom and bun crate

- Recipe book was rewritten and now includes handy diagrams
- Added music (currently only in a few select menus, more is to come)

## New Features

- Controls are explained when they are first useful
- Items now keep their rotation when put down
- First-person controller was improved and is now usable
- Added screenshot (F2) and 'sceneshot' (F4) features

## Changes

- Performance
  - Turning off lights in ovens when they are closed
  - Removed all godot physics
  - Rewrote settings hook system which avoids 'dangling' callbacks
  - Stopped sending list of all recipes to clients
- Maps
  - Converted all maps to new improved map format
  - Added all new crates and stations to 5star
  - Added cheese to Line
  - Reworked debug map
  - Added colorful walls
- Recipes
  - Nigiri can be assembled on plate
  - Tomato and leek is cut for use in curry
- Bots
  - Waiter now prioritizes orders
  - Fix dishwasher pick-drop loop
  - Fix simple bot not accepting orders
- Tooling
  - Client command line interface
    - Direct join to server at address
    - Option to render out items/tiles to PNG
  - Added debug overlay (F3) with node count pie chart (F3 + 1)
  - Replaytool got an option to render a recording directly to video via client
  - Added tool program to validate maps

## Other Changes

- Added game control that stops movement to rotate precisely
- Improved server logging
- Improved server list interface
- Game server now pauses to wait for players still loading or in explaination
  menu
- When completing recipes a checkmark icon is shown
- Settings are stored as JSON (was binary previously)
- Settings and profile are saved to respective XDG base directory
- Present "Ready?" "Go!" text with starting a game
- Added kitchen backdrop to setup menu
- Settings reset button is grayed out when default is already set
- Customer spawn cooldown was decreased
- Waiting messages in tutorial are moved to the top of the screen
- More items have cutting particles
- Readded walking animation
- Merged all components' makefiles into one central makefile
- Cannot place items on crates and trash anymore
- Fix bug where menus could be doubled-closed resulting in glitched states
- Fix camera sliding in from world origin when joining
- Fixed game crash on quit
- Item/tile messages in translations now show as icons
- Fix font color mismatch in website's server list by supporting 'dark mode' in
  registry

## Removed Features

- Removed pixel client
- Hint system was removed but mostly replaced by controls explaination
- Removed unplayable maps: conveyors_dot_com, depot, rivalry, factory and
  smallest
- Binary protocol via bincode was removed

# v2.3.5 Banana Chips <!-- 2025-08-08 -->

- Bug fixes
  - Fix game crashing when popups open
  - Fix item speech bubble rendering behind grass

# v2.3.4 Banana Chips <!-- 2025-07-19 -->

- New features
  - Player despawn animation
  - Added version menu
  - Added file picker for path settings
  - Server network options are now configurable
- Bug fixes:
  - Fix character menu on mobile
  - Prevent keyboard popup on mobile
  - Prevent console window popup on windows
  - Android system back button can close menus now
  - Fix buttons not clickable on bottom screen edge
  - Add missing rice and coconut crate to senior map
  - Add missing pan and lettuce to village map
  - Menus now dont draw over the camera notch on android
  - Fix small gaps between floor tiles

# v2.3.3 Banana Chips <!-- 2025-06-20 -->

- Bug fixes
  - Fix cursor selecting customers
  - Fix cursor prioritizing players over tiles
  - Fix cursor range too high for player selection
  - Decrease game size by using better texture compression

# v2.3.2 Banana Chips <!-- 2025-06-18 -->

- New features
  - Added optional headwear: cat ears, propellor hat, devil horns
  - Added map: Streetfood
  - Changed interact target behaviour to snap to interactable tiles
  - Added loading text when connecting to a server
  - Spectator camera now also zooms automatically to fit players on screen
  - Added new entity that spawns pedestrians for use in maps (used streetfood)
- Bug fixes and smaller improvements
  - Fixed crash when quitting the game that delayed window closing
  - Seperated cloth color options hairstyle selection
  - FPS display now renders on top of pinned orders
  - Chandeliers and lamps dont connect with counters anymore
  - Text in setup menu is now more readable when using cjk locale
  - LineEdit context menu does not popup when pressing escape key anymore
  - Setup menu can be launched directly from settings without game restart
  - Disable bot increase/decrease buttons in lobby menu if limits are reached
  - Fixed server list not loading because unknown mbedtls problems by falling
    back to unencrypted http
  - Fixed scene transition freezing before completely faded out
  - Improve localized error logging in the server
  - Fixed progress bars in item bubbles that were sticking out
  - Pausing now stops client-side timers
  - Fixed some lamps not having a collider
  - Marker now renders as always-on-top
  - Fixed scoreboard rank counter starting with zero
  - Replays can now be paused
  - Added tram and house models for future use
  - Added/Updated translations

# v2.3.1 Banana Chips <!-- 2025-04-06 -->

- Bug fixes / Maintenance:
  - Replace credits menu with a more elaborate "About" menu
  - Pausable game in singleplayer
  - Fix newlines in translations not being displayed correctly
  - Show message for empty scoreboards
  - Update protocol to support changes in Godot's JSON parser
  - Add button to show scoreboard in rating menu
  - Remove quit button from in-game menu to avoid confusion
  - Fix too long player names blocking game starting menu
  - Add missing pan to Bar map
  - New translations

# v2.3.0 Banana Chips <!-- 2024-01-20 -->

- New content:
  - Add two-handed mode for specific maps
  - New translations
- Bug fixes:
  - Refactor translation system
  - Fix crash with empty username string in character menu
  - Fix inconsistent maximum username length
  - Fix reconnect button

# v2.2.1 Banana Brûlée <!-- 2024-11-27 -->

- Fixes client and server version being incompatible within the same release
- Updated rust toolchain
- Fix errors in the build system

# v2.2.0 Banana Brûlée <!-- 2024-11-22 -->

- New content:
  - Replace pre-rendered recipe book with native version in-game
  - Chat messages now match the user color
  - Chat messages now support wrapping
  - New translations
- Bug fixes:
  - Fixed "Error from server: Already interacting" bug
  - Fixed clients trying to start tutorial in spectator mode
  - Fixed disappearing cursor
  - Fixed "c.play.allow_query_registry" not translated
  - Fixed rice color indistinguishable from plate color
  - Fixed missing setup menu anti-aliasing
  - Fixed dishwasher-bot crash in server
  - Fixed scroll behaviour when new chat message is received while chat is open
  - Fixed inconsistent background color in settings menu
  - Fixed popup menu focus
  - Fixed pinned order layout in RTL languages

# v2.1.1 Banana Appetizer <!-- 2024-10-01 -->

- Fixed bugs:
  - Customer had tie
  - Bot body color corrected
  - Fix player movement desync
- New Features:
  - Customer demand scaling based on chairs
  - Ask for consent to contact registry

# v2.1.0 Banana Appetizer <!-- 2024-09-30 -->

- New Content
  - Orders need to be accepted now
  - Current orders are pinned to screen
  - Server discoverability through mDNS and a global registry
  - Added dish washer bot
  - Added "Salad Store" map
  - Added "Anti Curry!" recipe set and map
  - First person mode
- Performance improvements
  - Optimized grass rendering
  - Combined floor meshes
- Bug fixes
  - Fixed broken RTL layout
  - Fix missing customers in Sushi Bar
  - Immediatly awarding points on fulfilled orders
  - Fix join button not working in jobby
  - Fix broken teleport in conveyors.com
  - Fix text entry settings resetting the cursor
  - Fix bots being counted as players
  - Many smaller fixes, reducing overall bugginess

# v2.0.0 Banana <!-- 2024-09-21 -->

- New burger recipes
- New bun recipes
- New items
- Improved translation system
- Interactive tutorial
- More intuitive active recipes
- Bug fixes

# v1.6.0 Apple Flavour <!-- 2024-09-02 -->

- Improved chat system
- Categorize settings with tabs
- Add input settings
- New translations

# v1.5.1 Apple Emitter <!-- 2024-08-25 -->

- Re-enables TLS because mbedtls in arch godot works again
- Support for more languages
- Fix glitchy chat input handling

# v1.5.0 Apple Emitter <!-- 2024-07-14 -->

# v1.4.0 Apple Doughnut <!-- 2024-08-07 -->

# v1.3.0 Apple Candy <!-- 2024-07-22 -->

# v1.2.1 Apple Biscuit <!-- 2024-07-14 -->

# v1.2.0 Apple Biscuit <!-- 2024-07-14 -->

# v1.1.0 Post-Jam Release <!-- 2024-07-11 -->

# v1.0.0 Purism Game Jam Release <!-- 2024-07-09 -->
