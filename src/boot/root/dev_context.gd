class_name DevContext
extends RefCounted
## What development tools may reach. They read; they do not rewire.

var events: AppEvents
var log: ILog
var pause: IPauseService
var scenes: SceneFlow
var flow: AppFlow
var profile: ProfileRepository
var settings: ISettingsStore
var router: ScreenRouter
var build: BuildConfig
var policy_cap: int = PlatformPolicy.FRAME_CAP
## For looking at a level without it.
var hud: Control
## Where a tool may add its own nodes.
var host: Node
