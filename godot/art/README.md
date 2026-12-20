# Mimic Keep • R31 field art

Rui Sun directed this art update. Models and generation scripts were authored with OpenAI Codex for this project. All meshes and materials were made locally. The scripts use no downloaded textures, models or image-generation service.

- `bestiary.png` is a shared 4 × 3 pose atlas, with 256 × 320 cells for iron, slime and straw. Walk animation is still driven by the existing four frames.
- `ranger_body.png` and `ranger_bow.png` are rendered at triple size and attached to the existing player rig at runtime. The original elemental string and aiming tracks are preserved.
- `meadow.png` is a baked procedural field. `contact.svg` supplies the small ground shadows.
- See `assets/sprites/keep/ATTRIBUTION.md` for wall and gate provenance.

The accompanying source package contains nine Blender 5.1.2 scenes, Python builders and the Godot background generator. The running game uses sprites and requires no Blender installation.


The siege update adds four scenes under source/bosses. Each boss has four walking poses, two skill poses and two gate attack poses. Ordinary enemies share a separate atlas for gate attacks. Godot draws state-dependent particles and reads the existing actor signals and timers.
The interface update adds source/regalia/mimi and source/regalia/dial. The four Mimi poses, blue enamel wheel, and three elemental coins were modelled in Blender 5.1.2 under Rui Sun's direction with OpenAI Codex. The menu and the field use the same artwork. New UI trim, glints, labels and shields are native Godot drawings. The older keep sprites remain for compatibility. No external textures, stock models or additional fonts were imported.
