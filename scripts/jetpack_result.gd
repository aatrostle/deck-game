class_name JetpackResult
extends RefCounted

## One player's outcome; shared by the existing score/session handoff.
var slot := 0
var finished := false
## Seconds, or -1 if unfinished.
var time := -1.0
## 1 for first, or 0 if unfinished. Equal places are a tie.
var place := 0
var rings_passed := 0
## All successful bashes, including those past the scoring cap.
var bashes := 0
var bash_points := 0
var points := 0
## Optional challenge-authored score-screen phrase.
var summary := ""
