# Steering Behaviours in Godot 4

### Short path for Exercise 1

If you are completing only the short tryout, read these parts first:

1. Requirements and Section 1.
2. “Desired velocity” in Section 2.
3. The starter table in Section 3.
4. Exercise 1 in Section 4.

Return to the remaining fundamentals before Exercises 2–4.
## What you will learn

This tutorial introduces steering behaviours by building a small crowd simulation in Godot 4.7.2. You will make agents seek targets, separate from nearby agents, turn gradually, and update without depending on scene-tree order.

After completing the tutorial, you should be able to:

1. Compute a seek desired velocity from a position and a target.
2. Compute separation from nearby agents, handle coincident agents, and combine separation with seek using weights.
3. Turn gradually by limiting both the steering force and the final speed.
4. Update a group using the same snapshot before moving any agent.
5. Use checks and the debug view to identify direction, timing, weighting, and update-order mistakes.

The finished technique is used by the scarecrows in Mimic Keep. They spread apart instead of walking as one overlapping group. In the full game, press **F3** to display their steering information.

Requirements:

- Godot 4.7.2
- A terminal
- Git Bash when running the wrapper script on Windows

The `godot` executable must be available from the terminal that will run the checks. On Windows, run this command in the same Git Bash session that you will use for `run-test.sh`:

```bash
godot --version
```

If the command is not found on Windows, a quoted full path to the executable can replace `godot` in direct commands such as `--version`, `--import`, and the direct check shown below. The wrapper script itself still runs a command named `godot` inside Git Bash, so a full path written only in the outer command does not fix the wrapper. Make `godot` available in Git Bash by placing a suitably named executable or shim on its `PATH`, or define and export a temporary function in that Git Bash session:

```bash
godot() { "/c/path/to/Godot_v4.7.2-stable_win64_console.exe" "$@"; }
export -f godot
godot --version
```

Replace the example path with the actual executable path. Using the console version of the Windows executable makes terminal output easier to read.

The teaching projects use the same main values as the game:

| Setting | Value |
|---|---:|
| Maximum speed | 45 px/s |
| Separation radius | 56 px |
| Separation weight | 2.0 |
| Maximum steering force | 120 px/s² |

## 1. Open the starter project

### First-run checklist

Run all three commands from the repository root. On Windows, use the same Git Bash session for every command.

```bash
godot --version
godot --headless --path teach/starter --import
GODOT_PROJECT=teach/starter ./scripts/run-test.sh check_ex1_seek.gd 60
```
From the Godot Project Manager:

1. Select **Import**.
2. Choose `teach/starter/project.godot`.
3. Open the imported project.
4. Run the main scene.

The main scene is:

```text
scenes/crowd_scene.tscn
```

To run another scene, open it in the editor and press **F6**. While a scene is running, click inside the running game viewport to give it input focus, then press the physical **F3** key on the keyboard to toggle the debug view. A successful toggle makes the circles and lines described in Section 8 appear and disappear. The input action is bound to F3's physical keycode, so an injected event that contains only a virtual keycode is not equivalent to a real key press and may do nothing.

In a fresh clone, this import is required once before the first check. Run it from the repository root:

```bash
godot --headless --path teach/starter --import
```

The project uses scripts with `class_name`, so the initial import allows Godot to register those classes. If it is skipped in a fresh clone, the check stops with parse errors such as `Could not find base class "Scenario"` and missing global class names.

Run the first check from the repository root in Git Bash:

```bash
GODOT_PROJECT=teach/starter ./scripts/run-test.sh check_ex1_seek.gd 60
```

The log is written to:

```text
logs/starter_check_ex1_seek_60fps.log
```

You can also run the check without the wrapper:

```bash
godot --headless --fixed-fps 60 --path teach/starter --script res://tests/check_ex1_seek.gd
```

Each assertion prints `PASS` or `FAIL`. A failed assertion is followed by a diagnostic hint, and any failure makes the process exit with code 1.

The starter is expected to fail. The important question is whether it fails for the exercise you have not implemented yet.

## 2. Steering behaviour fundamentals

### Desired velocity

A steering agent has a current velocity. A behaviour does not normally move the agent directly. Instead, it proposes a **desired velocity**.

For seek, the desired direction is:

```text
target position − agent position
```

Normalizing this vector makes its length 1. Multiplying it by the maximum speed produces a desired velocity in pixels per second.

The direction matters. Reversing the subtraction makes the agent move away from the target.

### Current velocity and steering force

Changing the current velocity immediately to the desired velocity would allow an agent to reverse direction in one frame. That looks mechanical and ignores acceleration.

Instead, calculate the difference:

```text
steering force = desired velocity − current velocity
```

This difference describes how the current velocity should change to approach the desired velocity.

The relationship between the three vectors can be read as a vector triangle:

```mermaid
flowchart LR
    O((Origin)) -->|Current velocity| C[Current endpoint]
    O -->|Desired velocity| D[Desired endpoint]
    C -->|Steering force = desired - current| D
```

The steering force points from the endpoint of the current velocity to the endpoint of the desired velocity.

### Two limits

The simulation applies two different limits.

First, it limits how much velocity may change during one physics tick:

```text
maximum velocity change = maximum force × delta
```

The maximum force is measured in px/s². Multiplying it by `delta` converts it into the allowed velocity change for this tick.

At 60 physics ticks per second:

```text
120 px/s² × 1/60 s = 2 px/s per tick
```

Second, after applying that change, the simulation limits the final velocity to the maximum speed of 45 px/s.

These limits have different jobs:

- The force limit controls how quickly the agent can turn or accelerate.
- The speed limit controls how fast the agent can travel.

Forgetting `delta` makes turning roughly 60 times too strong at 60 Hz. Multiplying by `delta` twice makes it roughly 60 times too weak.

### Combining behaviours

An agent may need to seek a target while also moving away from its neighbours. The behaviours are combined as a weighted sum.

Seek already produces a velocity in px/s. In the separation formula used here, one neighbour contributes a dimensionless push whose magnitude is between 0 and 1. However, the contributions from all nearby neighbours are added together, so the total separation push can exceed 1 in a crowded group.

To combine separation with seek meaningfully, scale it by both its weight and the maximum speed:

```text
combined desired =
    seek desired
    + separation push × separation weight × maximum speed
```

The combined result must then be limited to the maximum speed. This final limit is especially important in a crowd, where several separation contributions may point in similar directions and produce a large total.

Weights express priorities, but they are not independent of units. Adding values with incompatible scales can make one behaviour dominate even when the chosen weight looks reasonable.

### Decide, then move

When several agents interact, they must all make their decisions from the same world state.

A one-pass update causes a hidden ordering problem:

1. Agent A reads the world and moves.
2. Agent B reads the world after A has moved.
3. Agent B therefore sees a different version of the same physics tick.

Changing the order of the nodes can then change the simulation.

The solution is a two-phase update. Each agent completes the whole decision pipeline using the same snapshot. The simulation does not calculate seek for every agent in one loop and separation in another loop.

```mermaid
flowchart LR
    A[Take one world snapshot] --> B{Another moving agent?}
    B -- Yes --> C[Seek, separation, combine, and steer for that agent]
    C --> D[Store its new velocity]
    D --> B
    B -- No --> E[Write all stored velocities]
    E --> F[Move all agents]
```

Every decision uses the same snapshot. Only after all decisions are complete are the results applied.

This is important even when the difference is too small to see. A 0.01-pixel disagreement may be invisible but still proves that the result depends on child order.

### What steering does not do

Steering behaviours make local movement decisions. They do not provide pathfinding or a global plan.

An agent can seek a point and react to nearby neighbours, but it does not automatically know how to navigate a maze. Symmetrical situations can also produce balanced forces that leave an agent stuck. The optional wall challenge demonstrates one such case.

The approach in this tutorial is based on Craig Reynolds’s work on distributed group behaviour and autonomous steering:

- Craig W. Reynolds, “Flocks, Herds, and Schools: A Distributed Behavioral Model,” SIGGRAPH, 1987.
- Craig W. Reynolds, “Steering Behaviors For Autonomous Characters,” Game Developers Conference, 1999.

Godot 4.7 does not provide built-in seek or separation behaviours. `NavigationAgent2D` and `NavigationServer2D` provide velocity-based avoidance, but this tutorial implements the steering behaviours directly.

## 3. What is in the starter

You only need to edit:

```text
teach/starter/steering.gd
teach/starter/coordinator.gd
```

The other directories provide the surrounding project:

| Directory | Purpose |
|---|---|
| `support/` | Agents, snapshots, behaviour adapters, configuration, and debug drawing |
| `scenes/` | Six visual scenarios |
| `tests/` | Headless checks for the four exercises and the challenge |

The starter contains incomplete but runnable implementations:

| Part | Exercise | Starter behaviour |
|---|---:|---|
| `seek()` | 1 | Returns `Vector2.ZERO` |
| `separation()` | 2 | Returns `Vector2.ZERO` |
| `combine()` | 2 | Returns seek and ignores separation |
| `steer()` | 3 | Jumps immediately to the desired velocity |
| Coordinator | 4 | Calculates and moves agents one at a time |

The later functions are not completely empty because the exercises are progressive. After Exercise 1, seek should become visible even before Exercises 2–4 are complete.

Keep all existing function signatures unchanged.

## 4. Exercise 1 — Seek a target

**Learning objective:** Compute a desired velocity that points toward a target and never exceeds the maximum speed.

Open:

```text
teach/starter/steering.gd
```

Complete the `seek()` function.

The seek scene starts one agent at `(640, 400)`. Its first target is `(520, 280)`. After reaching that point, it seeks a second target at `(760, 280)`.

Open and run:

```text
scenes/seek_scene.tscn
```

Think through these questions before editing:

- Which subtraction produces a vector from the agent to the target?
- Why should the direction be normalized?
- Why should the normalized direction be multiplied by `max_speed`?
- What should happen if the agent is already exactly on the target?

Godot silently normalizes `Vector2.ZERO` to `(0, 0)`. Manually dividing by a zero length, however, can produce non-finite values without a script error. Handle the zero-distance case deliberately.

Run the check:

```bash
GODOT_PROJECT=teach/starter ./scripts/run-test.sh check_ex1_seek.gd 60
```

The check observes the real scene and requires:

- Movement toward the target from the first tick, within about 8 degrees.
- A smaller distance to the target after 60 ticks.
- A speed no greater than 45 px/s.
- Arrival within `distance / 45 + 1 second`.
- Zero velocity and finite coordinates when starting on the target.

Before implementation, the expected failure includes:

```text
FAIL: agent did not move on the first tick; expected movement toward the target (520.0, 280.0). seek may still return Vector2.ZERO.
```

If the agent moves but travels away from the target, check the subtraction order. If its speed depends on the initial distance, check whether you used the raw target vector instead of a normalized direction.

Continue only after Exercise 1 passes.

## 5. Exercise 2 — Separation and weighted combination

**Learning objective:** Calculate a separation push and combine it with seek.

Complete `separation()` and `combine()` in:

```text
teach/starter/steering.gd
```

Use these scenes:

```text
scenes/pair_scene.tscn
scenes/crowd_scene.tscn
```

The pair scene contains three useful arrangements:

1. Two agents placed 20 px apart.
2. Two agents placed at exactly the same position.
3. An agent with a target below it and a neighbour 30 px to its right.

The crowd scene contains a 4×3 grid with an initial gap of 10 px.

### Separation direction

For each nearby neighbour, the push should point from the neighbour toward the current agent:

```text
current position − neighbour position
```

Only neighbours closer than the 56 px radius contribute.

A neighbour near the edge of the radius should have little influence. A very close neighbour should have more influence. One possible strength model is:

```text
(radius − distance) / radius
```

This is close to 1 when the agents are very close and approaches 0 at the radius.

Add the contributions from all nearby neighbours.

### Agents at the same position

When two agents occupy the same point, their position difference is `(0, 0)`. That vector has no direction.

Use the stable spawn index to choose opposite directions for the two agents. Do not use child order: child order is exactly what Exercise 4 will prove must not control the result.

The `at_wall` parameter is not needed for Exercise 2. It is reserved for the optional challenge.

### Combining seek and separation

The combined desired velocity must include both behaviours:

- Seek should pull the agent toward its target.
- Separation should push it away from neighbours.
- Separation must be converted to the same scale as seek.
- The final desired velocity must not exceed the maximum speed.

Run the check:

```bash
GODOT_PROJECT=teach/starter ./scripts/run-test.sh check_ex2_separation.gd 60
```

The check requires:

- A pair to move apart with nearly equal speeds.
- Two coincident agents to remain finite and become at least 10 px apart after 60 ticks.
- Every pair in the crowd to remain at least 40 px apart from 3 to 5 seconds.
- An agent with a target below and a neighbour to its right to move both down and left.

A useful failure hint is:

```text
Separation may be zero or pointing toward the neighbour—check self_position - neighbour_position and the zero-distance tie-break.
```

If the agent moves down but not sideways, `combine()` may still be ignoring separation. If it moves sideways but not down, confirm that Exercise 1 passes and that separation has not overwhelmed seek.

## 6. Exercise 3 — Steering force and limits

**Learning objective:** Turn gradually by limiting the velocity change and final speed.

Complete `steer()` in:

```text
teach/starter/steering.gd
```

Open:

```text
scenes/turn_scene.tscn
```

The agent begins at `(700, 360)` while travelling right at 45 px/s. Its target is 180 px to the left at `(520, 360)`.

It cannot reverse direction instantly. It must first reduce its rightward velocity, turn, and then accelerate toward the target.

Your implementation needs to follow this sequence conceptually:

1. Find the difference between the desired and current velocities.
2. Limit that difference to `max_force × delta`.
3. Add the limited change to the current velocity.
4. Limit the resulting velocity to `max_speed`.

The order matters. Limiting only the desired velocity does not limit how sharply the current velocity changes.

Run:

```bash
GODOT_PROJECT=teach/starter ./scripts/run-test.sh check_ex3_steer.gd 60
```

The check requires:

- Speed no greater than 45 px/s.
- Velocity change no greater than 2 px/s per 60 Hz tick.
- Arrival at the target within 6 seconds.

The tick on which the agent stops exactly on the target is excluded from the per-tick velocity-change assertion. On that tick, `agent.gd` sets the velocity to zero as part of the arrival rule. That immediate stop is not produced by `steer()`, so it is not evidence that the steering-force limit was broken.

After Exercises 1 and 2, but before Exercise 3, you should see a failure similar to:

```text
FAIL: speed reached 45.0 px/s and velocity changed 90.0 px/s in one tick (tick 1); limits are 45 and 2. Subtract current velocity, apply max_force * delta, then cap final speed.
```

The agent already satisfies the 45 px/s speed cap. The failure occurs because its direction changes instantly from right at 45 px/s to left at 45 px/s, producing a 90 px/s velocity change in one tick.

## 7. Exercise 4 — Decide, then move

**Learning objective:** Update every agent from the same snapshot so that child order cannot affect the result.

Open:

```text
teach/starter/coordinator.gd
```

The starter coordinator uses one loop. For each agent, it takes a snapshot, calculates a velocity, and immediately moves that agent. The next agent therefore sees a partially updated world.

Rewrite the update as separate phases:

1. Collect the agents in a stable order.
2. Take one snapshot before any movement.
3. Calculate and store every moving agent’s new velocity from that snapshot.
4. Write back the stored velocities.
5. Move the agents.

Use spawn index as the stable identity. Scene-tree child order may change and should not affect which result belongs to which agent.

Open:

```text
scenes/order_scene.tscn
```

This scene uses a test-only behaviour that moves each agent toward the average x position of the **other agents**. It does not call your seek or separation functions, so Exercise 4 can be tested independently.

Run:

```bash
GODOT_PROJECT=teach/starter ./scripts/run-test.sh check_ex4_order.gd 60
```

The check runs the same initial state twice:

- Once with agents in spawn order.
- Once with their child order reversed.

It requires:

- Exactly identical positions on every tick for 120 ticks.
- Actual movement by every agent.
- Exactly equal first-decision speeds for a mirrored pair 20 px apart.

The starter produces a failure such as:

```text
FAIL: spawn #4 differs by 0.01 px at tick 52 after child order was reversed. An agent may be reading a neighbour that already moved this tick—snapshot first, then apply.
```

A difference of 0.01 px is nearly impossible to notice visually. The check matters because the disagreement reveals a real dependency on node order.

When all four exercises pass, run them together:

```bash
GODOT_PROJECT=teach/starter ./scripts/run-test.sh check_ex1_seek.gd 60
GODOT_PROJECT=teach/starter ./scripts/run-test.sh check_ex2_separation.gd 60
GODOT_PROJECT=teach/starter ./scripts/run-test.sh check_ex3_steer.gd 60
GODOT_PROJECT=teach/starter ./scripts/run-test.sh check_ex4_order.gd 60
```

## 8. Use the debug view

Press **F3** in any teaching scene.

The debug view displays:

| Drawing | Meaning |
|---|---|
| Cyan line | Current velocity, drawn as one second of movement |
| Orange line | Separation push scaled by 45 |
| White circle | The 56 px separation radius of a moving agent |
| Grey circle | An agent already standing at the wall |

The orange line does not include the separation weight. Showing the final weighted result would reveal too much of `combine()`.

Use the view together with the failure messages:

| Symptom | First thing to inspect |
|---|---|
| Agent travels away from its target | Subtraction direction in seek |
| Orange lines point toward neighbours | Subtraction direction in separation |
| Coincident agents never separate | Zero-distance tie-break |
| Movement is approximately 60 times too strong or weak | Missing or repeated `delta` |
| Agent seeks correctly but never moves sideways | Separation scaling or `combine()` |
| Reversing child order changes the result | Snapshot and update phases |
| Speed is valid but direction reverses instantly | Steering-force limit |

A check can tell you that an output is wrong. The debug view helps you connect that result to the decision the agent made.

## 9. Challenge — The wall

Complete Exercises 1–4 before attempting this challenge.

Open:

```text
scenes/wall_scene.tscn
```

Then run:

```bash
GODOT_PROJECT=teach/starter ./scripts/run-test.sh check_challenge_wall.gd 60
```

The scene places agents at the wall and drops other agents directly above them.

With the textbook two-dimensional separation from Exercise 2, some moving agents may stop approximately 28 px above the wall, directly over an agent already standing there. All four exercise checks can pass even though this scenario fails.

Investigate the problem without changing the four completed behaviours blindly.

Use F3 and consider:

- In which direction does the orange separation line point?
- In which direction does seek want the moving agent to travel?
- What happens when these two influences balance?
- Should an agent already standing at the wall affect a walking agent in exactly the same way as another walking agent?
- Which information is already available through the `at_wall` array?

The challenge check requires:

- Agents already at the wall never move.
- A walking agent never moves upward.
- Every walker reaches the wall within 15 seconds.
- A walker dropped over a standing agent lands at least 35 px to its side.

The challenge is deliberately beyond the four exercises. The goal is to adapt a general steering rule to the needs of a particular game without breaking the behaviour you already tested.

## 10. What the checks prove

Passing the checks demonstrates observable properties of your implementation:

- Agents move toward their targets.
- Nearby agents separate.
- Speed and steering changes respect their limits.
- Coincident agents stay finite.
- Reversing child order does not change the simulation.

The checks cannot prove that you understand why the solution works. Try to explain, in your own words:

- Why steering uses `desired − current`.
- Why force is multiplied by `delta`.
- Why separation must be scaled before being combined with seek.
- Why all agents must decide from the same snapshot.

If you cannot explain one of these decisions, use the relevant scene and deliberately introduce the mistake. The resulting failure and debug drawing often make the reason clearer.

For further study, Reynolds’s 1999 paper describes other behaviours such as flee, arrive, pursuit, evasion, and wander. You can apply the same pattern—desired velocity, weighted combination, limited steering, and snapshot-based group updates—to those behaviours.

For additional failure symptoms and debugging advice, see [`DEBUGGING.md`](DEBUGGING.md).

## References

Reynolds, Craig W. “Flocks, Herds, and Schools: A Distributed Behavioral Model.” *Proceedings of SIGGRAPH 1987*, 1987.

Reynolds, Craig W. “Steering Behaviors For Autonomous Characters.” *Game Developers Conference*, 1999.
