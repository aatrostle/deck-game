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
## Returned controllers that match more than one empty slot: device -> identity.
var waiting := {}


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
	waiting.erase(device)
	var index := slot_for_device(device)
	if index != -1:
		slots[index].connected = false
		slots[index].device = -1
	return index


## Gives a returning controller its old slot. When more than one empty slot
## matches, it waits for a button press instead of guessing; see reclaim().
func reconnect(device: int, identity: String) -> int:
	if slot_for_device(device) != -1:
		return -1
	var matches := _empty_slots(identity)
	if matches.size() > 1:
		waiting[device] = identity
	if matches.size() != 1:
		return -1
	return _restore(matches[0], device)


## A button press on a waiting controller takes the lowest-numbered matching
## slot, so players with identical controllers press in player order.
func reclaim(device: int) -> int:
	if not waiting.has(device):
		return -1
	var matches := _empty_slots(waiting[device])
	if matches.is_empty():
		return -1
	return _restore(matches[0], device)


## The slot the next press from a waiting controller would take, or -1.
func next_reclaim() -> int:
	var lowest := -1
	for identity: String in waiting.values():
		var matches := _empty_slots(identity)
		if not matches.is_empty() and (lowest == -1 or matches[0] < lowest):
			lowest = matches[0]
	return lowest


func _empty_slots(identity: String) -> Array[int]:
	var matches: Array[int] = []
	for i in slots.size():
		if not slots[i].connected and slots[i].identity == identity:
			matches.append(i)
	return matches


func _restore(index: int, device: int) -> int:
	waiting.erase(device)
	slots[index].device = device
	slots[index].connected = true
	return index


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
	waiting.clear()
