class_name InputConditioning
extends RefCounted
## Shipped defaults for steering, in one place so Phase 18's settings can feed them.

const DEAD_ZONE := 0.15
## 1 is linear; higher is gentler near the middle.
const CURVE := 1.0


static func steer(raw: float) -> float:
	var size := minf(absf(raw), 1.0)
	if size <= DEAD_ZONE:
		return 0.0
	return signf(raw) * pow((size - DEAD_ZONE) / (1.0 - DEAD_ZONE), CURVE)
