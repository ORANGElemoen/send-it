class_name RaceChallenge
extends Node
## A race to the top of one route between two or more climbers, started by a challenge
## (E on the rival waiting at the foot). A countdown, a GO, and whoever tops out first
## wins. It only knows `Climber`s, never who steers them: a rival bot, you, and one day
## another player on the network all go through the same rules.
##
## False start: climbing before GO puts the countdown back to the beginning.

signal tick(seconds_left: int)
signal false_start(who: Climber)
signal started
signal finished(winner: Climber, loser: Climber)
signal cancelled(reason: String)

enum Phase { COUNT, RUN, DONE }

var racers: Array[Climber] = []
var foot := Vector3.ZERO
var height := 14.0
var count_sec := 3.0
var timeout_sec := 240.0
var phase := Phase.COUNT
var elapsed := 0.0

var _left := 0.0
var _last_whole := -1
var _false := false


static func start(parent: Node, who: Array[Climber], route_foot: Vector3, route_height: float, countdown: float, timeout: float) -> RaceChallenge:
	var race := RaceChallenge.new()
	race.name = "RaceChallenge"
	race.racers = who
	race.foot = route_foot
	race.height = route_height
	race.count_sec = countdown
	race.timeout_sec = timeout
	race._left = countdown
	parent.add_child(race)
	return race


func _physics_process(delta: float) -> void:
	match phase:
		Phase.COUNT:
			for c in racers:
				if c.active and not c.player.is_bot:
					if _left < count_sec or not _false:
						false_start.emit(c)
					_false = true
					_left = count_sec
					_last_whole = -1
					return
			_false = false
			var whole := ceili(_left)
			if whole != _last_whole:
				_last_whole = whole
				tick.emit(whole)
			_left -= delta
			if _left <= 0.0:
				phase = Phase.RUN
				started.emit()
		Phase.RUN:
			elapsed += delta
			for c in racers:
				if _topped(c):
					_end(c)
					return
			if elapsed > timeout_sec:
				cancel("Nobody topped out in time. The race is off")


## True when this climber stands on top of the route.
func _topped(c: Climber) -> bool:
	var p := c.player.global_position
	return p.y > foot.y + height - 0.3 and not c.player.climbing and c.player.is_on_floor() \
		and Vector2(p.x - foot.x, p.z - foot.z).length() < 14.0


func _end(winner: Climber) -> void:
	phase = Phase.DONE
	var loser: Climber = null
	for c in racers:
		if c != winner:
			loser = c
	finished.emit(winner, loser)
	queue_free()


func cancel(reason: String) -> void:
	if phase == Phase.DONE:
		return
	phase = Phase.DONE
	cancelled.emit(reason)
	queue_free()
