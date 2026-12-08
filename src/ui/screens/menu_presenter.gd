class_name MenuPresenter
extends ScreenPresenter
## The placeholder menu on the stack. Replaced by Home in Phase 16.


func back_behaviour() -> BackBehaviour.Value:
	return BackBehaviour.Value.CONFIRM_QUIT
