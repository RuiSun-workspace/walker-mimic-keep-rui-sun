# Performance evidence

These are earlier A10 headless fixtures from [the performance logs](evidence/a10-perf), measured at fixed 60 fps. They do not establish final GPU frame times. See the log headers for setup.

- [Steering](evidence/a10-perf/godot_cost_steering_60fps.log) measured 8.96 microseconds per enemy per frame for 41 dispersed enemies and 12.21 when dense. The latter **missed** the 10 microsecond budget. The dense delta was 0.501 ms/frame. Close neighbours are the expensive case.
- [Cards](evidence/a10-perf/godot_cost_cards_60fps.log) measured mean 1.877 ms with none and 3.455 ms in the max fixture. The latter p95 was 5.439 ms, including CPU work only.
- [Effects](evidence/a10-perf/godot_cost_effects_60fps.log) measured +91.6 microseconds mean for R7 vs effects off.

These measurements predate the final balance, sound and UI passes. The parallel survival simulations are inappropriate for frame-time claims. A real-time look at a dense late wave in the exported build remains important.
