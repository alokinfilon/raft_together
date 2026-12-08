class_name PlaySceneAnchor
extends Node
## What the play scene offers a run. Minimal until Phase 9.

@export var camera: FollowCamera
@export var level_slot: Node3D


func is_complete() -> bool:
	return camera != null and level_slot != null
