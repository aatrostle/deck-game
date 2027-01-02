# deck-game

A 3D game for Steam Deck (Linux), macOS and Windows, built with Godot 4.8 and GDScript.

## Loop

1. Ask the coding agent for a change.
2. GitHub Actions tests it on every push.
3. Merging to main publishes a release with Linux, Windows and macOS builds.
4. On the Deck, run update.sh and play.

## Controls

Controller only.

| Where | Controls |
|---|---|
| Menus | D-pad or left stick up/down, A to confirm, B to go back |
| Lobby | Any button to join, then Start to choose a challenge, B to close the lobby |
| Playing | Left stick to move (relative to your camera), A or R2 to rise, B or L2 to sink, right stick to orbit, Y to change zoom, Start to pause |
| Lake knock-off (2-4 players) | X or L1 to dash where the left stick points and bash rivals off the ground; rise and sink do nothing |
| Ring race | R1 to boost, X or L1 to dash where the left stick points (forward if centred) and bash rivals in the way |

Let go of rise and sink in the air to hover. Near the ground the jetpack sets you down. Touching the water sends you back to your start, or in the ring race to the last ring you passed.

The game runs full screen and keeps the mouse pointer to itself. To quit from anywhere, hold View and Menu together for two seconds, or press Ctrl+Q on a keyboard.

## Terrain prototype (local setup)

Terrain3D v1.1.0-stable is pinned and provisioned by the setup script. On Linux/SteamOS, the script builds its GDExtension from source for the target runtime; it requires git, a C++ build toolchain, Python and SCons. The Windows/macOS binaries come from the pinned upstream release archive.

Generate the runtime heightmap and import it into Terrain3D before opening the project:

~~~sh
sudo apt-get install build-essential scons
bash tools/prepare_terrain3d.sh
python -m pip install -r tools/island_terrain/requirements.txt
python tools/island_terrain/generate.py --output-dir assets/terrain/island
godot --headless --editor --import
godot --headless --path . --script tools/import_terrain.gd
godot --headless --editor --import
godot --path .
~~~

Generated source and Terrain3D data are intentionally not committed; reproduce them from the scripts above. The island is about 1 km square (1024 samples at 1 m, four 512 m regions, centred on the world origin).

## Steam Deck setup (once)

1. Switch to Desktop Mode.
2. On GitHub, create a fine-grained token limited to this repo with **Contents: Read-only**, **Pull requests: Read-only**, and **Actions: Read-only** (the PR updater reads the PR head and downloads its Actions artifact).
3. In Konsole, save it (paste when prompted, then press Enter):

       mkdir -p ~/.config/deck-game
       (umask 077; read -rs t; echo "$t" > ~/.config/deck-game/token)

4. Save deck/update.sh from this repo to your home folder.
5. Run bash ~/update.sh.
6. In Steam, choose **Add a Non-Steam Game** and pick ~/Games/deck-game/deck-game.x86_64.

Run `bash ~/update.sh` again whenever you want the newest published release. To test the current pull request before it is merged, run `bash ~/update.sh --pr 17` (replace 17 with the PR number). The PR option installs only an artifact from a successful CI run for the exact current PR commit; it will not fall back to main or an older commit.

## macOS

Builds are not notarized, so macOS will block them on first launch.
Allow the app under System Settings > Privacy & Security.
