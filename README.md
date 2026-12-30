# deck-game

A 3D game for Steam Deck (Linux), macOS and Windows, built with Godot 4.8 and GDScript.

## Loop

1. Ask the coding agent for a change.
2. GitHub Actions tests it on every push.
3. Merging to main publishes a release with Linux, Windows and macOS builds.
4. On the Deck, run update.sh and play.

## Controls

Left stick or WASD to move, A or Space to jump, Start or Esc to quit.

## Terrain prototype (local editor)

The island is the current main scene. Its generated runtime heightmap is intentionally not committed; generate it before opening the project in Godot:

~~~
python -m pip install -r tools/island_terrain/requirements.txt
python tools/island_terrain/generate.py --output-dir assets/terrain/island --world-size 80 --vertical-range 16
godot --path .
~~~

The original starter demo remains available as res://scenes/demo.tscn.

## Steam Deck setup (once)

1. Switch to Desktop Mode.
2. On GitHub, create a fine-grained token limited to this repo with **Contents: Read-only**.
3. In Konsole, save it (paste when prompted, then press Enter):

       mkdir -p ~/.config/deck-game
       (umask 077; read -rs t; echo "$t" > ~/.config/deck-game/token)

4. Save deck/update.sh from this repo to your home folder.
5. Run bash ~/update.sh.
6. In Steam, choose **Add a Non-Steam Game** and pick ~/Games/deck-game/deck-game.x86_64.

Run bash ~/update.sh again whenever you want the newest build.

## macOS

Builds are not notarized, so macOS will block them on first launch.
Allow the app under System Settings > Privacy & Security.
