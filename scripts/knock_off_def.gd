class_name KnockOffDef
extends ChallengeDef

## Tuning for lake knock-off; the values are in data/knock_off.tres. The dash
## reuses the Bash values of ChallengeDef.

@export_group("Rounds")
## A match is at most this many rounds.
@export var rounds := 3
## Winning this many ends the match early.
@export var wins_needed := 2
@export var countdown := 3.0
## Time to read the round result before the ground returns.
@export var break_time := 3.0
## Last players falling this close together tie.
@export var tie_window := 0.5

@export_group("Ground")
@export var arena_radius := 12.0
@export var piece_size := 3.0
## Height of the ground above the water.
@export var ground_height := 1.5
@export var shrink_start := 30.0
## From the first piece dropping to the last.
@export var shrink_duration := 30.0
@export var warning_time := 1.5

@export_group("Movement")
@export var move_speed := 7.0
