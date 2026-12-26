class_name Rider
extends RefCounted
## State of one rider and motorcycle. Race changes it; views only read it.

enum State { RIDE, FLY, DOWN, RUN, REMOUNT, FINISHED, WRECKED, BUSTED }

var name := "Rider"
var faction := "brotherhood"
var character := ""            # playable character id, for humans
var bike_id := "nile_runner"
var paint := Color.WHITE
var suit := Color.WHITE
var trim := Color.WHITE
var head := "human"
var body := "sport"

var human := -1                # 0 or 1 for players, -1 for AI
var ally := false
var enforcer := false
var escort := false            # the ally a chapter asks you to protect

# performance (metres, seconds)
var top := 50.0
var accel := 11.0
var handling := 1.0
var braking := 1.0
var durability := 100.0
var weight := 180.0
var stability := 1.0
var grip_bonus := 0.0
var armor := 0
var power := 1.0
var toughness := 1.0
var skill := 1.0
var aggression := 0.4

var state := State.RIDE
var z := 0.0
var x := 0.0
var y := 0.0
var v := 0.0
var lv := 0.0
var vy := 0.0
var airborne := false
var lean := 0.0
var ground_vy := 0.0

var body_z := 0.0              # the rider when off the bike
var body_x := 0.0
var body_y := 0.0
var body_vz := 0.0
var body_vx := 0.0
var body_vy := 0.0
var timer := 0.0
var safe := 0.0                # brief invulnerability after remounting

var stamina := 100.0
var condition := 100.0
var weapon := "fists"
var attack_side := 0           # -1 left, 1 right, 0 none
var attack_kick := false
var attack_t := 0.0
var attack_done := false
var cooldown := 0.0
var blocking := false
var dodge := 0.0
var stun := 0.0
var jam := 0.0
var slick := 0.0
var recoil := 0.0

var ka := 0.0                  # special meter 0..100
var special := ""
var special_t := 0.0
var slipstream := 0.0

var finish_time := -1.0
var place := 0

var think := 0.0
var lane := 0.0
var input := {"throttle": false, "brake": false, "steer": 0.0, "attack": 0, "kick": false, "block": false, "special": false}

var stats := {"knockdowns": 0, "near_miss": 0, "crashes": 0, "disarms": 0, "attacks": 0,
	"manuscript": 0, "prisoners": 0, "sites": 0, "ally_hits": 0, "top_speed": 0.0}


func riding() -> bool:
	return state == State.RIDE


func off_bike() -> bool:
	return state == State.FLY or state == State.DOWN or state == State.RUN or state == State.REMOUNT


func out() -> bool:
	return state == State.FINISHED or state == State.WRECKED or state == State.BUSTED


func mph() -> float:
	return v / 0.44704


## Where the camera should look.
func focus_z() -> float:
	return body_z if off_bike() else z


func focus_x() -> float:
	return body_x if off_bike() else x
