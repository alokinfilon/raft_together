@abstract
class_name IContactSink
extends RefCounted
## Where things in the world say what touched the raft. Reporting records; it decides nothing.

@abstract func report(contact: ContactReport) -> void
