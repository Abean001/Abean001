# Continuation

## Resume here

1. Sign in to Roblox Studio on the development machine. Do not publish.
2. Open `Buplix/Roblox/Places/Buplix.rbxlx`.
3. Follow `Studio/LOCAL_IMPORT.md` to import `Exports/Fbx` and run `Studio/PrepareDeli.luau`.
4. Enable Mesh / Image APIs if runtime mesh modules are used.
5. Press Play and fix any Output errors from the server bootstrap or the client HUD.
6. Complete one turkey order: clock in, ask the customer questions, slice turkey and cheese, weigh, wrap, label, and hand off.
7. Record the real Studio result in `TEST_RESULTS.md`.

## Rebuild

```bash
cd Buplix
blender --background --python AssetGenerators/generate_assets.py -- --root .
blender --background --python AssetGenerators/build_deli_scene.py -- --root .
cd Roblox
lune run Tests/run.luau
rojo build default.project.json -o Places/Buplix.rbxlx
```

## Do not treat as finished

Scripts, generators, and a built place file are not a completed deli simulator. The full catalog, equipment detail, conversations, co-op, shifts, and art pass remain open.
