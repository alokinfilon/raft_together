class_name RunPhase
extends RefCounted
## There is no paused value: pause is a set of holds (IPauseService).

enum Value { PREPARING, COUNTDOWN, ACTIVE, RECOVERING, WON, LOST, LEAVING }
