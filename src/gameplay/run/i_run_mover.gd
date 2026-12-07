@abstract
class_name IRunMover
extends RefCounted
## Something posed from run time alone, so pause and retry cannot desynchronise it.

@abstract func pose(run_time: float) -> void
