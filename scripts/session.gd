class_name Session
extends RefCounted

## The local lobby: who is in it, which controller each player holds, and the
## scores. It outlives every challenge round and is reset only when closed.

const MAX_PLAYERS := 4
const COLORS: Array[Color] = [Color("e8473f"), Color("3f7fe8"), Color("f2c230"), Color("48b85c")]


class Slot:
	var device := -1
	var identity := ""
	var connected := true
	var round_score := 0
	var total := 0


var slots: Array[Slot] = []


func slot_for_device(device: int) -> int:
	for i in slots.size():
		if slots[i].connected and slots[i].device == device:
			return i
	return -1


## Returns the new player's index, or -1 if the device cannot join.
func join(device: int, identity: String) -> int:
	if slots.size() >= MAX_PLAYERS or slot_for_device(device) != -1:
		return -1
	var slot := Slot.new()
	slot.device = device
	slot.identity = identity
	slots.append(slot)
	return slots.size() - 1


func disconnect_device(device: int) -> int:
	var index := slot_for_device(device)
	if index != -1:
		slots[index].connected = false
		slots[index].device = -1
	return index


## Gives a returning controller its old slot. Does nothing when more than one
## empty slot matches, rather than guessing which player it is.
func reconnect(device: int, identity: String) -> int:
	var matches: Array[int] = []
	for i in slots.size():
		if not slots[i].connected and slots[i].identity == identity:
			matches.append(i)
	if matches.size() != 1 or slot_for_device(device) != -1:
		return -1
	slots[matches[0]].device = device
	slots[matches[0]].connected = true
	return matches[0]


func has_connected_player() -> bool:
	for slot in slots:
		if slot.connected:
			return true
	return false


func record_round(scores: Array[int]) -> void:
	for i in slots.size():
		slots[i].round_score = scores[i]
		slots[i].total += scores[i]


func reset() -> void:
	slots.clear()
