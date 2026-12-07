class_name EnemyStateMachine
extends RefCounted
## EnemyStateMachine — explicit AI states with validated transitions.
## Idle -> Patrol -> Investigate -> Alert -> Search -> Combat -> Defeated
## Cheap to run: the owner decides how often `tick` is called (see update_interval).

enum State { IDLE, PATROL, INVESTIGATE, ALERT, SEARCH, COMBAT, DEFEATED }

signal state_changed(from: int, to: int)

const TRANSITIONS := {
	State.IDLE: [State.PATROL, State.ALERT, State.INVESTIGATE, State.COMBAT, State.DEFEATED],
	State.PATROL: [State.IDLE, State.INVESTIGATE, State.ALERT, State.COMBAT, State.DEFEATED],
	State.INVESTIGATE: [State.SEARCH, State.ALERT, State.COMBAT, State.PATROL, State.DEFEATED],
	State.ALERT: [State.COMBAT, State.SEARCH, State.INVESTIGATE, State.DEFEATED],
	State.SEARCH: [State.PATROL, State.INVESTIGATE, State.COMBAT, State.IDLE, State.DEFEATED],
	State.COMBAT: [State.SEARCH, State.ALERT, State.INVESTIGATE, State.DEFEATED],
	State.DEFEATED: [],
}

var state: int = State.IDLE
var time_in_state: float = 0.0
var previous_state: int = State.IDLE


func can_transition(to: int) -> bool:
	return to in TRANSITIONS.get(state, [])


func transition(to: int, force: bool = false) -> bool:
	if to == state:
		return false
	if not force and not can_transition(to):
		return false
	previous_state = state
	state = to
	time_in_state = 0.0
	state_changed.emit(previous_state, to)
	return true


func tick(delta: float) -> void:
	time_in_state += delta


func state_name() -> String:
	return State.keys()[state]


func is_defeated() -> bool:
	return state == State.DEFEATED


func is_hostile() -> bool:
	return state == State.COMBAT or state == State.ALERT
