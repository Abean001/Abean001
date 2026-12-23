# Continuation

## Resume here

1. Sign in to Roblox Studio on the development machine. Do not publish.
2. Open `Buplix/Roblox/Places/Buplix.rbxlx`.
3. Enable Mesh / Image APIs.
4. Press Play and fix any Output errors from `MeshRuntime`, the server bootstrap, or the client HUD.
5. Complete one turkey order: clock in, ask the customer questions, slice turkey and cheese, weigh, wrap, label, and hand off.
6. Record the real Studio result in `TEST_RESULTS.md`.

## Rebuild

```bat
cd Buplix
blender --background --python AssetGenerators/generate_assets.py -- --root .
cd Roblox
lune run Tests/run.luau
rojo build default.project.json -o Places/Buplix.rbxlx
```

## Do not treat as finished

Scripts, generators, and a built place file are not a completed deli simulator. The full catalog, equipment detail, conversations, co-op, shifts, and art pass remain open.
