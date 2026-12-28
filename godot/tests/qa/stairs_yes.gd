extends RefCounted
## ST2: a click with the Stairs tool lays a green plan, and a click on stairs that stand opens their pictures. The scripts written before that
## clicked once: after their click this presses the hammer, or the bin for stairs that stand.


static func yes(f) -> void:
	var plan = f.stairs().plan
	if plan.open():
		if plan.now.kind == "new":
			plan.build()
		else:
			plan.bin()
