class_name ChallengeDef
extends Resource

## Data for one challenge. An empty ring list means free flight.

@export var title := ""
@export var description := ""
## x and z are world positions, y is the height above the ground or sea.
@export var rings: Array[Vector3] = []
@export var ring_radius := 3.0
@export var time_limit := 120.0
