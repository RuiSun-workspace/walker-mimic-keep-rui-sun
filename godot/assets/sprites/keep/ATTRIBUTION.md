# Mimic Keep artwork

Rui Sun directed the original keep and the R31 art update.

| Images | Origin |
| --- | --- |
| `keep_wall.png`, `keep_gate_1.png`, `keep_gate_2.png` | New geometry, materials and lighting scripted in Blender 5.1.2 with OpenAI Codex. Editable scene and generator in `source/wall/` in the art delivery. |
| `mimi_keep_0.png`, `mimi_keep_1.png`, `mimi_keep_open.png` | Existing Mimic Keep sprites retained. Original keep art by Rui Sun and Claude Code. See the original project's `tools/blender/build_keep_art.py` and credits. |

The replacement wall is a 1280 × 200 sprite placed at (0, 520). Both 144 × 94 damage overlays use the existing `gate_crop.txt` coordinates (568, 88). No third-party meshes or textures were added. The R12 generator in the original repository produces the previous wall design.


The UI update renders Mimi from art/regalia/mimi.png, made in Blender 5.1.2 with OpenAI Codex and directed by Rui Sun. The old Mimi assets above remain for compatibility with the original scene and tools. See source/regalia/mimi in the delivery for the new .blend and generator.
