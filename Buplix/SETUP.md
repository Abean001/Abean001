# Setup

## Tools used

- Blender 5.3.1
- Rojo 7.8.1
- Lune 0.11.2
- Roblox Studio

## Rebuild assets

From the `Buplix` directory on macOS:

```bash
blender --background --python AssetGenerators/generate_assets.py -- --root .
blender --background --python AssetGenerators/build_deli_scene.py -- --root .
```

On Windows the same scripts run with the local Blender executable. Add `--preview` to `generate_assets.py` to also write Cycles preview renders into `Renders/`.

The generator writes:

- editable `.blend` files under `Blender/`
- FBX exports under `Exports/Fbx/`
- mesh JSON under `Exports/Meshes/`
- Luau mesh modules under `Roblox/src/Shared/Assets/Meshes/`
- `ASSET_MANIFEST.json`

## Build the place

```bash
cd Roblox
rojo build default.project.json -o Places/Buplix.rbxlx
```

Open `Places/Buplix.rbxlx` in Roblox Studio after signing in.

In Experience Settings, enable Mesh / Image APIs. EditableMesh and EditableImage are required to display the original generated meshes.

Set the place's maximum player count to 2.

## Run logic tests

```bash
cd Roblox
lune run Tests/run.luau
```

## Controls

- Mouse look is locked in first person.
- Left Alt frees or relocks the cursor so the order pad and scale buttons can be clicked.
- E uses the station or item under the crosshair.
- Clock in at the time clock to start a customer.

## Import note

The current playable place expects the FBX files in `Exports/Fbx` to be imported in signed-in Studio, then `Studio/PrepareDeli.luau` to place them. Follow `Studio/LOCAL_IMPORT.md`. Runtime EditableMesh modules remain in the repository as source data. They are not a substitute for that Studio import. Do not publish unless that is explicitly requested.
