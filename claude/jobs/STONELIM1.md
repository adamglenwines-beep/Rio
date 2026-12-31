# STONELIM1: The first town went over its stone limit

Adam's wish, 31 Dec 2026. **Looked into, v1.608: no fault.** Stone cut before the limit still comes in from the quay; the camp cuts none over the limit (test in `godot/tests/boats_live_test.gd`).

- [x] **The scripted first town went over its stone limit: find out why, and fix it.**
  - First the cause, measured: play the scripted first town and write down each time stone is taken or promised, and which one passes the limit. Fix only then.
  - **What must stay:** he can still commit to a large quay now and have the stone brought later. A fix that refuses the quay until all its stone is there is wrong.
  - *Done when* the cause is written here, the scripted first town stays within its limit, and a test commits to a quay larger than the stone in store and sees it finished as stone arrives.
