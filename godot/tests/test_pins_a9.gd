extends SceneTree
## A9 Step 2 pins (CHANGE-BRIEF.md §4.1): what the scarecrows and the spawner do NOW, before any
## steering exists. Runs the real main scene. Scarecrows are placed only with Game.spawn_scarecrow();
## the archer moves only by keyboard events (Input.parse_input_event, A/D); everything else is read.
## The only writes are the setup writes the earlier tests make: spawning_enabled, game.rng.seed right
## after reset(), and the archer's process_mode (test_rules.gd:60-62, :93). No scarecrow variable is
## assigned and no scarecrow method is called.
##   ./scripts/run-test.sh test_pins_a9.gd 30     (and 60, 144)
##
## Frame model (as test_pins_a7.gd:8-16). The script resumes on SceneTree.physics_frame, which is
## emitted before the nodes' physics step of that tick. Setup (spawns, keys) is done at such a resume,
## so the nodes act on it in the same step: tick t of a scenario is the t-th nodes' step after its
## setup, and the resume after it shows its result. Every per-tick amount is derived from the tick
## length, read from the delta the engine hands a node; nothing assumes 60.
##
## CHANGES = numbers CHANGE-BRIEF.md changes on purpose (R2, R3, R5, R9, R10); re-pinned in their own
## commit after the change. INVARIANT = must survive the change (R1, R5, R9, §4.2).
## Measured at --fixed-fps 30, 60 and 144: every number below was the same at all three rates
## (the tick is 1/60 s at each; the archer's AnimationTree runs on the physics clock, archer.tscn:194),
## so there is one set.
##
## Re-pinned 2026-12-12 (A9 Step F, after Steps A-E): the six CHANGES rows that failed after the change,
## exactly the ones CHANGE-BRIEF.md predicts, now pin what the game measures with steering (R2, R5;
## 7a03c7e) and pack spawns (R9; 1eb7e2a). Each old pin stays in a comment beside the new one. The
## per-tick x series of (b) and (c) are pinned at 6 decimals and compared exactly as float32: positions
## are float32, and between 256 and 1024 px a float32 step is >= 3.05e-5 px, so a 6-decimal value rounds
## back to the very float32 measured. No INVARIANT row and no row that still passed was changed.

const MAIN := preload("res://game/main.tscn")
const PACK_START := 30.0          # s; CHANGE-BRIEF.md §4.0 (not in tuning.gd until the change)

# ---- scenario design (chosen, not measured) ----------------------------------------------------
const A_SPAWN := Vector2(200, 100)
const B_LEFT := Vector2(630, 100)                  # 20 px apart in x, same y
const B_RIGHT := Vector2(650, 100)
const C_POINT := Vector2(400, 100)                 # both scarecrows here
const D_STANDING := Vector2(640, Tuning.SCARECROW_STOP_Y)
const D_WALKER := Vector2(640, -40)                # spawned one tick after D_STANDING
const E_WALL_XS := [300.0, 640.0, 980.0]
const E_TICKS := 120                               # ticks of gate damage watched in (e)
const WALL_HOLD_TICKS := 30                        # ticks watched after the last walker lands in (a)-(d)
const WALK_CAP_TICKS := 3000                       # give up on a walk after this many ticks
const F_SEED := 7
const F_DEADZONE := 8.0                            # px; as tools/balance_sim.gd:56-59
const STEP_EPS := 1e-4                             # px; position is float32 (ulp 6.1e-5 near 530)
const HP_EPS := 1e-9                               # gate_hp is a float64
const X_EPS := 1e-3                                # px; spawn x is pinned to 4 decimals

# ---- INVARIANT: measured on baseline 2026-12-12 ------------------------------------------------
const A_WALL_TICK := 574           # measured on baseline 2026-12-12: 430 px at 0.75 px/tick, last step 0.25
# measured on baseline 2026-12-12: (f) spawn events before PACK_START, [tick, x, scarecrows added]
const F_SPAWNS_BEFORE := [
	[60, 560.5481, 1], [240, 880.2012, 1], [416, 1104.4673, 1], [589, 837.8662, 1], [759, 988.3707, 1],
	[926, 936.5927, 1], [1091, 115.7193, 1], [1252, 287.9043, 1], [1412, 1060.9705, 1],
	[1568, 503.1537, 1], [1722, 107.2866, 1]]

# ---- CHANGES: re-pinned 2026-12-12 after the change (A9 Step F) ---------------------------------
# (b) and (c): x of each scarecrow on every tick until both stand at the wall, tick 1 first.
#   Old pin (baseline 2026-12-12): x stays the spawn x (630 / 650, 400 / 400) on every tick.
#   Changed by R2 (separation; 7a03c7e): the pair pushes apart from tick 1.
#   Pinned as measured on 2026-12-12 (logs/godot_test_pins_a9_60fps.log of 585ada6): the ticks on which
#   x still changes (HEAD, tick 1 first), then the value x holds on every later tick through the tick
#   both stand at the wall (HOLD, through TICKS). _series() expands this to one float32 per tick.
const B_TICKS := 581               # (b) both at the wall on tick 581; x holds from tick 202
const B_X1_HOLD := 612.000549
const B_X2_HOLD := 667.999451
const B_X1_HEAD := [
	629.970032, 629.910156, 629.820313, 629.700500, 629.550659, 629.370728, 629.160706, 628.920532, 628.650085, 628.349243,
	628.017944, 627.655945, 627.263062, 626.838989, 626.383362, 625.895508, 625.374512, 624.856445, 624.349182, 623.853027,
	623.368408, 622.895630, 622.434998, 621.986816, 621.551270, 621.128601, 620.718933, 620.322449, 619.939209, 619.569214,
	619.212524, 618.869019, 618.538635, 618.221252, 617.916687, 617.624695, 617.345093, 617.077576, 616.821838, 616.577576,
	616.344482, 616.122192, 615.910339, 615.708557, 615.516479, 615.333801, 615.160034, 614.994873, 614.838013, 614.689026,
	614.547546, 614.413269, 614.285889, 614.165039, 614.050415, 613.941711, 613.838684, 613.741028, 613.648499, 613.560791,
	613.477722, 613.398987, 613.324402, 613.253784, 613.186890, 613.123535, 613.063538, 613.006714, 612.952942, 612.902039,
	612.853821, 612.808167, 612.764954, 612.724060, 612.685303, 612.648621, 612.613892, 612.581055, 612.549927, 612.520508,
	612.492615, 612.466248, 612.441284, 612.417664, 612.395325, 612.374146, 612.354126, 612.335144, 612.317200, 612.300232,
	612.284180, 612.268982, 612.254578, 612.240967, 612.228088, 612.215881, 612.204346, 612.193420, 612.183044, 612.173218,
	612.163940, 612.155151, 612.146851, 612.138977, 612.131531, 612.124512, 612.117859, 612.111572, 612.105591, 612.099915,
	612.094543, 612.089478, 612.084656, 612.080139, 612.075867, 612.071777, 612.067932, 612.064270, 612.060852, 612.057617,
	612.054504, 612.051575, 612.048828, 612.046204, 612.043701, 612.041382, 612.039185, 612.037109, 612.035095, 612.033203,
	612.031433, 612.029724, 612.028137, 612.026611, 612.025208, 612.023865, 612.022583, 612.021362, 612.020203, 612.019104,
	612.018066, 612.017090, 612.016174, 612.015320, 612.014526, 612.013733, 612.013000, 612.012329, 612.011658, 612.011047,
	612.010437, 612.009888, 612.009338, 612.008850, 612.008362, 612.007935, 612.007507, 612.007080, 612.006714, 612.006348,
	612.005981, 612.005676, 612.005371, 612.005066, 612.004822, 612.004578, 612.004333, 612.004089, 612.003845, 612.003662,
	612.003479, 612.003296, 612.003113, 612.002930, 612.002747, 612.002625, 612.002502, 612.002380, 612.002258, 612.002136,
	612.002014, 612.001892, 612.001770, 612.001648, 612.001587, 612.001526, 612.001465, 612.001404, 612.001343, 612.001282,
	612.001221, 612.001160, 612.001099, 612.001038, 612.000977, 612.000916, 612.000854, 612.000793, 612.000732, 612.000671,
	612.000610]
const B_X2_HEAD := [
	650.029968, 650.089844, 650.179688, 650.299500, 650.449341, 650.629272, 650.839294, 651.079468, 651.349915, 651.650757,
	651.982056, 652.344055, 652.736938, 653.161011, 653.616638, 654.104492, 654.625488, 655.143555, 655.650818, 656.146973,
	656.631592, 657.104370, 657.565002, 658.013184, 658.448730, 658.871399, 659.281067, 659.677551, 660.060791, 660.430786,
	660.787476, 661.130981, 661.461365, 661.778748, 662.083313, 662.375305, 662.654907, 662.922424, 663.178162, 663.422424,
	663.655518, 663.877808, 664.089661, 664.291443, 664.483521, 664.666199, 664.839966, 665.005127, 665.161987, 665.310974,
	665.452454, 665.586731, 665.714111, 665.834961, 665.949585, 666.058289, 666.161316, 666.258972, 666.351501, 666.439209,
	666.522278, 666.601013, 666.675598, 666.746216, 666.813110, 666.876465, 666.936462, 666.993286, 667.047058, 667.097961,
	667.146179, 667.191833, 667.235046, 667.275940, 667.314697, 667.351379, 667.386108, 667.418945, 667.450073, 667.479492,
	667.507385, 667.533752, 667.558716, 667.582336, 667.604675, 667.625854, 667.645874, 667.664856, 667.682800, 667.699768,
	667.715820, 667.731018, 667.745422, 667.759033, 667.771912, 667.784119, 667.795654, 667.806580, 667.816956, 667.826782,
	667.836060, 667.844849, 667.853149, 667.861023, 667.868469, 667.875488, 667.882141, 667.888428, 667.894409, 667.900085,
	667.905457, 667.910522, 667.915344, 667.919861, 667.924133, 667.928223, 667.932068, 667.935730, 667.939148, 667.942383,
	667.945496, 667.948425, 667.951172, 667.953796, 667.956299, 667.958618, 667.960815, 667.962891, 667.964905, 667.966797,
	667.968567, 667.970276, 667.971863, 667.973389, 667.974792, 667.976135, 667.977417, 667.978638, 667.979797, 667.980896,
	667.981934, 667.982910, 667.983826, 667.984680, 667.985474, 667.986267, 667.987000, 667.987671, 667.988342, 667.988953,
	667.989563, 667.990112, 667.990662, 667.991150, 667.991638, 667.992065, 667.992493, 667.992920, 667.993286, 667.993652,
	667.994019, 667.994324, 667.994629, 667.994934, 667.995178, 667.995422, 667.995667, 667.995911, 667.996155, 667.996338,
	667.996521, 667.996704, 667.996887, 667.997070, 667.997253, 667.997375, 667.997498, 667.997620, 667.997742, 667.997864,
	667.997986, 667.998108, 667.998230, 667.998352, 667.998413, 667.998474, 667.998535, 667.998596, 667.998657, 667.998718,
	667.998779, 667.998840, 667.998901, 667.998962, 667.999023, 667.999084, 667.999146, 667.999207, 667.999268, 667.999329,
	667.999390]
const C_TICKS := 588               # (c) both at the wall on tick 588; x holds from tick 232
const C_X1_HOLD := 372.000275
const C_X2_HOLD := 427.999725
const C_X1_HEAD := [
	399.971649, 399.914948, 399.829865, 399.716400, 399.574554, 399.404266, 399.205536, 398.978333, 398.722595, 398.438263,
	398.125275, 397.783569, 397.413025, 397.013550, 396.584961, 396.127106, 395.639740, 395.122559, 394.575134, 393.996887,
	393.386780, 392.759277, 392.137482, 391.521667, 390.912201, 390.309387, 389.713593, 389.125183, 388.544525, 387.971985,
	387.407990, 386.852905, 386.307129, 385.771088, 385.245148, 384.729706, 384.225159, 383.731842, 383.250122, 382.780334,
	382.322754, 381.877655, 381.445282, 381.025818, 380.619415, 380.226196, 379.846252, 379.479584, 379.126160, 378.785950,
	378.458832, 378.144653, 377.843231, 377.554352, 377.277771, 377.013214, 376.760376, 376.518921, 376.288544, 376.068878,
	375.859558, 375.660217, 375.470520, 375.290070, 375.118500, 374.955444, 374.800537, 374.653412, 374.513763, 374.381226,
	374.255463, 374.136169, 374.023041, 373.915771, 373.814087, 373.717712, 373.626373, 373.539825, 373.457825, 373.380157,
	373.306580, 373.236877, 373.170868, 373.108368, 373.049164, 372.993103, 372.940033, 372.889801, 372.842224, 372.797180,
	372.754547, 372.714172, 372.675964, 372.639801, 372.605560, 372.573151, 372.542480, 372.513428, 372.485931, 372.459900,
	372.435272, 372.411957, 372.389893, 372.369019, 372.349243, 372.330536, 372.312836, 372.296082, 372.280212, 372.265198,
	372.251007, 372.237549, 372.224823, 372.212769, 372.201385, 372.190613, 372.180389, 372.170715, 372.161560, 372.152893,
	372.144714, 372.136963, 372.129639, 372.122681, 372.116119, 372.109894, 372.104004, 372.098419, 372.093140, 372.088165,
	372.083435, 372.078979, 372.074738, 372.070740, 372.066956, 372.063354, 372.059967, 372.056763, 372.053711, 372.050842,
	372.048126, 372.045563, 372.043121, 372.040802, 372.038605, 372.036530, 372.034576, 372.032715, 372.030975, 372.029327,
	372.027771, 372.026276, 372.024872, 372.023529, 372.022278, 372.021088, 372.019958, 372.018890, 372.017883, 372.016937,
	372.016022, 372.015167, 372.014343, 372.013580, 372.012848, 372.012146, 372.011505, 372.010895, 372.010315, 372.009766,
	372.009247, 372.008759, 372.008301, 372.007843, 372.007416, 372.007019, 372.006653, 372.006287, 372.005951, 372.005646,
	372.005341, 372.005066, 372.004791, 372.004547, 372.004303, 372.004059, 372.003845, 372.003632, 372.003448, 372.003265,
	372.003082, 372.002930, 372.002777, 372.002625, 372.002472, 372.002350, 372.002228, 372.002106, 372.001984, 372.001892,
	372.001801, 372.001709, 372.001617, 372.001526, 372.001434, 372.001343, 372.001282, 372.001221, 372.001160, 372.001099,
	372.001038, 372.000977, 372.000916, 372.000854, 372.000793, 372.000763, 372.000732, 372.000702, 372.000671, 372.000641,
	372.000610, 372.000580, 372.000549, 372.000519, 372.000488, 372.000458, 372.000427, 372.000397, 372.000366, 372.000336,
	372.000305]
const C_X2_HEAD := [
	400.028351, 400.085052, 400.170135, 400.283600, 400.425446, 400.595734, 400.794464, 401.021667, 401.277405, 401.561737,
	401.874725, 402.216431, 402.586975, 402.986450, 403.415039, 403.872894, 404.360260, 404.877441, 405.424866, 406.003113,
	406.613220, 407.240723, 407.862518, 408.478333, 409.087799, 409.690613, 410.286407, 410.874817, 411.455475, 412.028015,
	412.592010, 413.147095, 413.692871, 414.228912, 414.754852, 415.270294, 415.774841, 416.268158, 416.749878, 417.219666,
	417.677246, 418.122345, 418.554718, 418.974182, 419.380585, 419.773804, 420.153748, 420.520416, 420.873840, 421.214050,
	421.541168, 421.855347, 422.156769, 422.445648, 422.722229, 422.986786, 423.239624, 423.481079, 423.711456, 423.931122,
	424.140442, 424.339783, 424.529480, 424.709930, 424.881500, 425.044556, 425.199463, 425.346588, 425.486237, 425.618774,
	425.744537, 425.863831, 425.976959, 426.084229, 426.185913, 426.282288, 426.373627, 426.460175, 426.542175, 426.619843,
	426.693420, 426.763123, 426.829132, 426.891632, 426.950836, 427.006897, 427.059967, 427.110199, 427.157776, 427.202820,
	427.245453, 427.285828, 427.324036, 427.360199, 427.394440, 427.426849, 427.457520, 427.486572, 427.514069, 427.540100,
	427.564728, 427.588043, 427.610107, 427.630981, 427.650757, 427.669464, 427.687164, 427.703918, 427.719788, 427.734802,
	427.748993, 427.762451, 427.775177, 427.787231, 427.798615, 427.809387, 427.819611, 427.829285, 427.838440, 427.847107,
	427.855286, 427.863037, 427.870361, 427.877319, 427.883881, 427.890106, 427.895996, 427.901581, 427.906860, 427.911835,
	427.916565, 427.921021, 427.925262, 427.929260, 427.933044, 427.936646, 427.940033, 427.943237, 427.946289, 427.949158,
	427.951874, 427.954437, 427.956879, 427.959198, 427.961395, 427.963470, 427.965424, 427.967285, 427.969025, 427.970673,
	427.972229, 427.973724, 427.975128, 427.976471, 427.977722, 427.978912, 427.980042, 427.981110, 427.982117, 427.983063,
	427.983978, 427.984833, 427.985657, 427.986420, 427.987152, 427.987854, 427.988495, 427.989105, 427.989685, 427.990234,
	427.990753, 427.991241, 427.991699, 427.992157, 427.992584, 427.992981, 427.993347, 427.993713, 427.994049, 427.994354,
	427.994659, 427.994934, 427.995209, 427.995453, 427.995697, 427.995941, 427.996155, 427.996368, 427.996552, 427.996735,
	427.996918, 427.997070, 427.997223, 427.997375, 427.997528, 427.997650, 427.997772, 427.997894, 427.998016, 427.998108,
	427.998199, 427.998291, 427.998383, 427.998474, 427.998566, 427.998657, 427.998718, 427.998779, 427.998840, 427.998901,
	427.998962, 427.999023, 427.999084, 427.999146, 427.999207, 427.999237, 427.999268, 427.999298, 427.999329, 427.999359,
	427.999390, 427.999420, 427.999451, 427.999481, 427.999512, 427.999542, 427.999573, 427.999603, 427.999634, 427.999664,
	427.999695]
const B_WALL_GAP := 55.998901      # re-pinned (R2, 7a03c7e); old pin 20.0 (baseline 2026-12-12)
const C_WALL_GAP := 55.999451      # re-pinned (R2, 7a03c7e); old pin 0.0 (baseline 2026-12-12)
const D_LAND_X := 678.042603       # re-pinned (R5, 7a03c7e); old pin 640.0: it landed on the standing one
# (f) spawn events from PACK_START on, [tick, x of the first scarecrow added, scarecrows added].
# Re-pinned (R9 packs; 1eb7e2a): 18 events, every one numbered a multiple of 3 (12, 15, ...) is a pack of 3.
const F_SPAWNS_AFTER := [
	[1873, 472.5290, 3], [2320, 567.9755, 1], [2461, 731.8849, 1], [2600, 650.2397, 3],
	[3010, 1024.5717, 1], [3140, 644.8488, 1], [3267, 1132.8312, 3], [3644, 776.1727, 1],
	[3763, 689.0020, 1], [3881, 508.1140, 3], [4227, 503.9114, 1], [4336, 844.6903, 1],
	[4444, 423.3449, 3], [4762, 1158.2363, 1], [4862, 1002.2548, 1], [4961, 87.9870, 3],
	[5253, 773.8058, 1], [5346, 1129.9153, 1]]
# Re-pinned A10 Revision 22 (the 6 ignition damage): the chase bot wins again, so the 18th event [5346, 1129.9153, 1]
# happens again (as in the 1eb7e2a pin). Revision 19.1 pin: the first 17 only.
# Re-pinned A10 run 8d (CHANGE-BRIEF.md Revision 19.1, straight shots): the chase bot now loses the run at tick
# 5314, so the 18th event of the 1eb7e2a pin, [5346, 1129.9153, 1], no longer happens; the first 17 are unchanged.
# Old pin (baseline 2026-12-12, before packs): 30 single spawns from PACK_START on, [tick, x, count]:
#	[1873, 487.2622, 1], [2022, 567.9755, 1], [2168, 731.8849, 1], [2312, 671.3198, 1],
#	[2454, 1024.5717, 1], [2593, 644.8488, 1], [2730, 1171.1466, 1], [2864, 776.1727, 1],
#	[2996, 689.0020, 1], [3126, 524.1180, 1], [3254, 503.9114, 1], [3380, 844.6903, 1],
#	[3504, 436.3215, 1], [3625, 1158.2363, 1], [3745, 1002.2548, 1], [3862, 88.9865, 1],
#	[3978, 773.8058, 1], [4092, 1129.9153, 1], [4204, 178.3256, 1], [4314, 435.4268, 1],
#	[4422, 742.8502, 1], [4528, 160.3681, 1], [4632, 78.5288, 1], [4735, 613.5623, 1],
#	[4836, 462.4601, 1], [4936, 998.5999, 1], [5034, 111.8747, 1], [5130, 416.4284, 1],
#	[5224, 429.0088, 1], [5317, 309.1609, 1]
# Re-pinned A10 run 8d (Revision 19.1): the archer fires straight up unless a mark can be shot, so the chase bot
# (which stands under the scarecrow nearest the wall) hits only that column. Old pins (baseline 2026-12-12):
# tick 5401, WON, gate 100.0, 36 kills.
const F_END_TICK := 5401           # re-pinned A10 Revision 22; run 8d: 5314
const F_END_STATE := "WON"         # re-pinned A10 Revision 22; run 8d: "LOST"
const F_END_GATE_HP := 100.0       # re-pinned A10 Revision 22; run 8d: 0.0
const F_END_KILLS := 38            # re-pinned A10 Revision 24 (auto-aim with lead is back: 2 more kills); Revision 22: 36; run 8d: 31


## Reads the delta the engine hands to _physics_process; it writes nothing in the game.
class TickProbe extends Node:
	var delta := 0.0
	func _physics_process(d: float) -> void:
		delta = d


var game: Game
var tick := 0.0                    # s per physics tick, measured
var changes: Array[String] = []
var invariant: Array[String] = []
var passed := 0
var failed := 0

var scen := ""
var f := 0                         # ticks completed since the scenario's setup
var spawn_events: Array = []       # (f) [tick, x, count]
var held_key := KEY_NONE

var wall_prev := {}                # instance id -> position, for scarecrows at the wall
var wall_checked := 0
var wall_moves := 0
var wall_detail := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = MAIN.instantiate() as Game
	game.spawning_enabled = false
	root.add_child(game)
	var probe := TickProbe.new()
	root.add_child(probe)
	game.enemies.child_entered_tree.connect(_on_enemy_added)
	await process_frame
	for i in 3:
		await physics_frame
	tick = probe.delta
	print("INFO tick %.17f s (1 / physics_ticks_per_second = %.17f); SCARECROW_SPEED x tick = %.9f px" % [
		tick, 1.0 / Engine.physics_ticks_per_second, Tuning.SCARECROW_SPEED * tick])
	_inv("setup: the tick handed to nodes is 1 / physics_ticks_per_second",
		tick > 0.0 and is_equal_approx(tick, 1.0 / Engine.physics_ticks_per_second), "tick %.17f" % tick)

	await _scen_a()
	await _scen_pair("b", B_LEFT, B_RIGHT, _series(B_X1_HEAD, B_X1_HOLD, B_TICKS),
		_series(B_X2_HEAD, B_X2_HOLD, B_TICKS), B_WALL_GAP)
	await _scen_pair("c", C_POINT, C_POINT, _series(C_X1_HEAD, C_X1_HOLD, C_TICKS),
		_series(C_X2_HEAD, C_X2_HOLD, C_TICKS), C_WALL_GAP)
	await _scen_d()
	await _scen_e()
	await _scen_f()
	_inv("a scarecrow at the wall never moves (%d scarecrow-ticks in (a)-(f))" % wall_checked,
		wall_checked > 0 and wall_moves == 0, wall_detail)

	print("== CHANGES (changed on purpose: CHANGE-BRIEF.md R2, R3, R5, R9, R10; re-pinned after the change) ==")
	for line in changes:
		print(line)
	print("== INVARIANT (must survive the change: R1, R5, R9, §4.2) ==")
	for line in invariant:
		print(line)
	print("RESULT test_pins_a9: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


# ---- checks -------------------------------------------------------------------------------------

func _record(group: Array[String], name: String, ok: bool, detail: String) -> void:
	if ok:
		passed += 1
		group.append("PASS %s" % name)
	else:
		failed += 1
		group.append("FAIL %s  %s" % [name, detail])


func _chg(name: String, ok: bool, detail: String = "") -> void:
	_record(changes, name, ok, detail)


func _inv(name: String, ok: bool, detail: String = "") -> void:
	_record(invariant, name, ok, detail)


# ---- stepping and setup -------------------------------------------------------------------------

## One physics tick; then the wall watcher reads every live scarecrow.
func _step() -> void:
	await physics_frame
	f += 1
	_watch_wall()


func _watch_wall() -> void:
	var seen := {}
	for c in game.enemies.get_children():
		var s := c as Scarecrow
		if s == null or s.is_queued_for_deletion() or s.is_dead():
			continue
		var id := s.get_instance_id()
		seen[id] = true
		if wall_prev.has(id):
			wall_checked += 1
			if s.position != wall_prev[id]:
				wall_moves += 1
				wall_detail += "[%s f=%d %s -> %s] " % [scen, f, str(wall_prev[id]), str(s.position)]
		if s.at_wall:
			wall_prev[id] = s.position
		else:
			wall_prev.erase(id)
	for id in wall_prev.keys():
		if not seen.has(id):
			wall_prev.erase(id)


## Clean field, spawning off, archer on or off. Returns at a physics_frame resume, so the next nodes'
## step is tick 1 of whatever is set up next.
func _fresh(archer_on: bool) -> void:
	scen = ""
	game.spawning_enabled = false
	game.reset()
	game.archer.process_mode = Node.PROCESS_MODE_INHERIT if archer_on else Node.PROCESS_MODE_DISABLED
	await process_frame
	await physics_frame
	wall_prev.clear()


func _begin(name: String) -> void:
	scen = name
	f = 0
	print("---- scenario %s ----" % name)


func _hold(ticks: int) -> void:
	for i in ticks:
		await _step()


# ---- input --------------------------------------------------------------------------------------

func _send_key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


## Holds `want` (KEY_NONE = no key): releases the key held before, presses the new one.
func _hold_key(want: Key) -> void:
	if want == held_key:
		return
	if held_key != KEY_NONE:
		_send_key(held_key, false)
	if want != KEY_NONE:
		_send_key(want, true)
	held_key = want


## The balance_sim "chase" choice (tools/balance_sim.gd:46-59), sent as A/D key events.
func _chase() -> void:
	var best: Scarecrow = null
	for e in get_nodes_in_group("enemies"):
		var s := e as Scarecrow
		if s and (best == null or s.position.y > best.position.y):
			best = s
	var want := KEY_NONE
	if best != null:
		var dx := best.position.x - game.archer.position.x
		if dx > F_DEADZONE:
			want = KEY_D
		elif dx < -F_DEADZONE:
			want = KEY_A
	_hold_key(want)


# ---- listeners (read only) ----------------------------------------------------------------------

func _on_enemy_added(n: Node) -> void:
	if scen != "f":
		return
	var s := n as Scarecrow
	var t := f + 1                          # added during the nodes' step of tick f + 1
	if not spawn_events.is_empty() and int(spawn_events.back()[0]) == t:
		spawn_events.back()[2] += 1
	else:
		spawn_events.append([t, s.position.x, 1])


# ---- scenarios ----------------------------------------------------------------------------------

## (a) One scarecrow alone at (200, 100).
func _scen_a() -> void:
	await _fresh(false)
	_begin("a")
	var s := game.spawn_scarecrow(A_SPAWN)
	var expect_step := Tuning.SCARECROW_SPEED * tick
	var x_bad := 0
	var x_detail := ""
	var step_bad := 0
	var step_detail := ""
	var max_err := 0.0
	var wall_tick := -1
	var last_step := 0.0
	var prev_y := s.position.y
	while wall_tick < 0 and f < WALK_CAP_TICKS:
		await _step()
		var dy := s.position.y - prev_y
		prev_y = s.position.y
		if s.position.x != A_SPAWN.x:
			x_bad += 1
			x_detail += "[f=%d x=%.6f] " % [f, s.position.x]
		if s.at_wall:
			wall_tick = f
			last_step = dy
		else:
			var err := absf(dy - expect_step)
			max_err = maxf(max_err, err)
			if err > STEP_EPS:
				step_bad += 1
				step_detail += "[f=%d dy=%.6f] " % [f, dy]
	var y_wall := s.position.y
	await _hold(WALL_HOLD_TICKS)
	print("MEASURED a: wall at tick %d, y %.6f, last step %.6f, largest error of a step against %.6f before it %.9f, x %.6f" % [
		wall_tick, y_wall, last_step, expect_step, max_err, s.position.x])
	_inv("(a) x stays %.0f on every tick until the wall (%d ticks)" % [A_SPAWN.x, wall_tick],
		x_bad == 0 and wall_tick > 0, x_detail)
	_inv("(a) y grows by SCARECROW_SPEED x tick (%.6f px) on every tick before the wall (+-%s)" % [
		expect_step, str(STEP_EPS)], step_bad == 0 and wall_tick > 1, step_detail)
	_inv("(a) on the wall tick y = SCARECROW_STOP_Y exactly and the step is at most SCARECROW_SPEED x tick",
		y_wall == Tuning.SCARECROW_STOP_Y and last_step > 0.0 and last_step <= expect_step + STEP_EPS,
		"y %.6f step %.6f" % [y_wall, last_step])
	_inv("(a) reaches the wall on tick %d" % A_WALL_TICK, wall_tick == A_WALL_TICK, "measured %d" % wall_tick)


## The pinned per-tick x series (Step F): `head` on ticks 1..head.size(), then `hold` through tick
## `total`. Stored as float32, the type of a position, so a 6-decimal pin compares exactly.
func _series(head: Array, hold: float, total: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for v: float in head:
		out.append(v)
	while out.size() < total:
		out.append(hold)
	return out


## (b)/(c) Two walking scarecrows spawned at p1 and p2. x1/x2: the pinned x of each on ticks 1, 2, ...
func _scen_pair(name: String, p1: Vector2, p2: Vector2, x1: PackedFloat32Array, x2: PackedFloat32Array,
		gap_pin: float) -> void:
	await _fresh(false)
	_begin(name)
	var s1 := game.spawn_scarecrow(p1)
	var s2 := game.spawn_scarecrow(p2)
	var w1 := -1
	var w2 := -1
	var x_bad := 0
	var x_detail := ""
	var all_finite := true
	while (w1 < 0 or w2 < 0) and f < WALK_CAP_TICKS:
		await _step()
		all_finite = all_finite and s1.position.is_finite() and s2.position.is_finite()
		# Re-pinned (Step F): was `x != p1.x or x != p2.x` (x stays the spawn x); now the pinned series.
		if f > x1.size() or f > x2.size() or s1.position.x != x1[f - 1] or s2.position.x != x2[f - 1]:
			x_bad += 1
			x_detail += "[f=%d x %.6f %.6f] " % [f, s1.position.x, s2.position.x]
		if w1 < 0 and s1.at_wall:
			w1 = f
		if w2 < 0 and s2.at_wall:
			w2 = f
	var gap := absf(s2.position.x - s1.position.x)
	var both := w1 > 0 and w2 > 0
	await _hold(WALL_HOLD_TICKS)
	print("MEASURED %s: wall at ticks %d and %d, x %.6f and %.6f, gap at the wall %.6f px, finite %s" % [
		name, w1, w2, s1.position.x, s2.position.x, gap, all_finite])
	_chg("(%s) x of both equals the pinned per-tick series (from spawn x %.0f, %.0f) on every tick until both stand at the wall (%d ticks)" % [
		name, p1.x, p2.x, x1.size()], both and x_bad == 0 and maxi(w1, w2) == x1.size() and x1.size() == x2.size(),
		"%s; both at the wall on tick %d, pinned %d ticks" % [x_detail, maxi(w1, w2), x1.size()])
	_chg("(%s) x gap when both stand at the wall = %.1f px" % [name, gap_pin],
		both and absf(gap - gap_pin) <= STEP_EPS, "measured %.6f (wall ticks %d %d)" % [gap, w1, w2])


## (d) One scarecrow standing at the wall at x 640; a walker dropped onto it one tick later.
func _scen_d() -> void:
	await _fresh(false)
	_begin("d")
	var st := game.spawn_scarecrow(D_STANDING)
	await _step()
	var wk := game.spawn_scarecrow(D_WALKER)
	var spawn_f := f
	var st_bad := 0
	var st_detail := ""
	var up := 0
	var prev_y := wk.position.y
	var land_f := -1
	while land_f < 0 and f < WALK_CAP_TICKS:
		await _step()
		if st.position != D_STANDING or not st.at_wall:
			st_bad += 1
			st_detail += "[f=%d %s wall=%s] " % [f, str(st.position), st.at_wall]
		if wk.position.y < prev_y:
			up += 1
		prev_y = wk.position.y
		if wk.at_wall:
			land_f = f
	var land := wk.position
	for i in WALL_HOLD_TICKS:
		await _step()
		if st.position != D_STANDING or not st.at_wall:
			st_bad += 1
			st_detail += "[f=%d %s wall=%s] " % [f, str(st.position), st.at_wall]
	print("MEASURED d: walker spawned after tick %d, lands at tick %d (%d ticks) at (%.6f, %.6f); standing one %s" % [
		spawn_f, land_f, land_f - spawn_f, land.x, land.y, str(st.position)])
	_inv("(d) the scarecrow standing at the wall never moves and stays at the wall (%d ticks)" % f,
		st_bad == 0, st_detail)
	_inv("(d) the walker's y never decreases", up == 0 and land_f > 0, "%d upward ticks" % up)
	_chg("(d) the walker lands at x %.1f" % D_LAND_X, land_f > 0 and absf(land.x - D_LAND_X) <= STEP_EPS,
		"measured %.6f (dx %.6f from the standing one)" % [land.x, land.x - D_STANDING.x])


## (e) Three scarecrows standing at the wall: gate HP per tick.
func _scen_e() -> void:
	await _fresh(false)
	_begin("e")
	for x: float in E_WALL_XS:
		game.spawn_scarecrow(Vector2(x, Tuning.SCARECROW_STOP_Y))
	var expect := E_WALL_XS.size() * Tuning.SCARECROW_GATE_DPS * tick
	var g0 := game.gate_hp
	var start := g0
	var bad := 0
	var detail := ""
	for i in E_TICKS:
		await _step()
		var drop := g0 - game.gate_hp
		g0 = game.gate_hp
		if absf(drop - expect) > HP_EPS:
			bad += 1
			detail += "[f=%d drop=%.12f] " % [f, drop]
	print("MEASURED e: gate %.9f -> %.9f in %d ticks; expected %.12f per tick" % [start, game.gate_hp, E_TICKS, expect])
	_inv("(e) gate HP falls by %d x SCARECROW_GATE_DPS x tick (%.6f) on every tick (%d ticks)" % [
		E_WALL_XS.size(), expect, E_TICKS], bad == 0 and game.state == Game.State.PLAYING, detail)


## (f) Seed 7, the real spawner, the archer active and driven by A/D toward the scarecrow nearest the wall.
func _scen_f() -> void:
	await _fresh(true)
	game.reset()
	game.rng.seed = F_SEED
	game.spawning_enabled = true
	_begin("f")
	spawn_events.clear()
	var cap := ceili((Tuning.SURVIVE_TIME + 1.0) / tick)
	while game.state == Game.State.PLAYING and f < cap:
		_chase()
		await _step()
	_hold_key(KEY_NONE)
	var end_f := f
	var state_name: String = Game.State.keys()[game.state]

	var before: Array = []
	var after: Array = []
	for e: Array in spawn_events:
		if e[0] * tick < PACK_START:
			before.append(e)
		else:
			after.append(e)
	var txt := PackedStringArray()
	for e: Array in spawn_events:
		txt.append("[%d, %.4f, %d]" % e)
	print("MEASURED f: %d spawn events (%d before %.0f s): %s" % [spawn_events.size(), before.size(), PACK_START,
		", ".join(txt)])
	print("MEASURED f: end at tick %d, state %s, gate %.9f, kills %d, elapsed %.9f" % [end_f, state_name,
		game.gate_hp, game.kills, game.elapsed])

	_inv("(f) every spawn event before %.0f s (tick, x, 1 scarecrow) equals the measured %d" % [
		PACK_START, F_SPAWNS_BEFORE.size()], _same_events(before, F_SPAWNS_BEFORE), _diff(before, F_SPAWNS_BEFORE))
	_chg("(f) every spawn event from %.0f s on (tick, x, count) equals the measured %d" % [
		PACK_START, F_SPAWNS_AFTER.size()], _same_events(after, F_SPAWNS_AFTER), _diff(after, F_SPAWNS_AFTER))
	_chg("(f) the run ends at tick %d, %s, gate %.1f, %d kills" % [F_END_TICK, F_END_STATE, F_END_GATE_HP,
		F_END_KILLS], end_f == F_END_TICK and state_name == F_END_STATE
		and absf(game.gate_hp - F_END_GATE_HP) <= HP_EPS and game.kills == F_END_KILLS,
		"measured tick %d %s gate %.9f kills %d" % [end_f, state_name, game.gate_hp, game.kills])


func _same_events(got: Array, pinned: Array) -> bool:
	if got.size() != pinned.size():
		return false
	for i in got.size():
		if int(got[i][0]) != int(pinned[i][0]) or int(got[i][2]) != int(pinned[i][2]) \
				or absf(float(got[i][1]) - float(pinned[i][1])) > X_EPS:
			return false
	return true


func _diff(got: Array, pinned: Array) -> String:
	var out := "measured %d events, pinned %d; " % [got.size(), pinned.size()]
	for i in maxi(got.size(), pinned.size()):
		var g: String = "-" if i >= got.size() else "[%d, %.4f, %d]" % got[i]
		var p: String = "-" if i >= pinned.size() else "[%d, %.4f, %d]" % pinned[i]
		if g != p:
			out += "#%d got %s pinned %s; " % [i, g, p]
	return out
