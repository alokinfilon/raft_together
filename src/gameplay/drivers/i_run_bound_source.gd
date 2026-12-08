@abstract
class_name IRunBoundSource
extends IIntentSource
## A source that needs to know the course. The run composer binds it to each run.

## path is the middle of the course; pose returns the raft's RaftPose.
@abstract func bind(path: PackedVector3Array, pose: Callable) -> void
@abstract func unbind() -> void
