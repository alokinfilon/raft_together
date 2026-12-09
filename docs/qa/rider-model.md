# Replacing the rider with a generated model (Tripo or similar)

The built bear (`tools/make_models.gd`) is our own work and ships today. A sculpted model from an AI generator looks much better. Use one only when all of these are true:

1. **Terms checked.** Read the generator's terms for the plan you use *before* generating: who owns the output, whether free-plan outputs are public or need credit, whether commercial and children's-app use is allowed. Record the plan, the date and the terms link in `docs/asset-licence-register.md`. If unsure, ask a lawyer. Do not use another person's or studio's model.
2. **Made by us.** Generate from our own prompt (or our own picture). Never from another game's art.
3. **Phone-sized.** Aim for under 20 000 triangles, one 1024 px texture, a `.glb` under 5 MB.

## Steps

1. Generate the model. Prompt idea: *a cute cartoon orange bear cub sitting with legs forward, holding a paddle, wearing a small red life vest, friendly expression, game character, low poly friendly, clean PBR*. Choose a sitting pose, not a standing one. If the tool offers a polygon limit, set about 10 000 to 20 000.
2. Download as `.glb`. Save it as `art/characters/bear_tripo.glb` (the project imports it by itself; the file goes through Git LFS like the other art).
3. Look at it: `godot --path . res://tools/model_viewer.tscn -- --model=res://art/characters/bear_tripo.glb` (add `--flip` if it looks away from the sail; glTF models usually face +Z, our forward is -Z). The line printed on start shows the triangle count and the scale applied. Turn it with the mouse.
4. Tell Claude it passed. The raft scene's `BearRider` node is then pointed at the new file, keeping the `RiderMotion` script so it still leans and tilts.
5. Add the register row (source, plan, date, licence terms) and keep the built bear as the fallback.
