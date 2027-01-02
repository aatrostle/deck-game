class_name ChallengeDef
extends Resource

## Data for one challenge: where it happens, what runs it, and its tuning.

@export var title := ""
@export var description := ""
## Inclusive lobby-size bounds used by menus and campaign route selection.
@export_range(1, 4) var min_players := 1
@export_range(1, 4) var max_players := 4

func is_available_for_player_count(player_count: int) -> bool:
	return player_count >= min_players and player_count <= max_players

@export_group("Scenes")
@export var world_scene: PackedScene
## Resolved from the world's root. Empty means the world root itself.
@export var location_path: NodePath
## Placed under the location. It must have Spawns/Player1 to Spawns/Player4.
@export var runtime_scene: PackedScene
## Replaces the world's environment during this challenge. Never modified.
@export var environment: Environment
## Weather or similar, added under the runtime and freed with it.
@export var effect_scene: PackedScene

# Jetpack ring race tuning. All provisional: see docs/challenges.
@export_group("Race")
@export var ring_radius := 3.0
@export var time_limit := 120.0

@export_group("Boost")
@export var boost_duration := 2.0
@export var boost_cooldown := 5.0
@export var boost_speed_scale := 1.35
@export var boost_acceleration_scale := 1.35
@export var boost_turn_scale := 0.65

@export_group("Bash")
## How close a dashing player must get to a rival to hit them.
@export var bash_range := 1.5
## Speed added by the dash, on top of the speed already flown, for this long.
@export var bash_dash_speed := 16.0
@export var bash_dash_duration := 0.2
@export var bash_cooldown := 1.5
## Sideways speed given to the player who is hit, in metres per second.
@export var bash_knockback := 10.0
@export var bash_slow_scale := 0.8
@export var bash_slow_duration := 0.8

@export_group("Points")
@export var place_points: Array[int] = [50, 35, 20, 10]
@export var finish_points := 20
@export var bash_points := 5
@export var scored_bashes := 4
