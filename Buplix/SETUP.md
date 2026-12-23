# Setup

## Tools used

- Blender 5.3.1
- Rojo 7.8.1
- Lune 0.11.2
- Roblox Studio

## Rebuild assets

From the `Buplix` directory:

```bat
"C:\Users\Docker\tools\blender-5.3.1-windows-x64\blender.exe" --background --python AssetGenerators\generate_assets.py -- --root .
```

Add `--preview` to also write Cycles preview renders into `Renders/`.

The generator writes:

- editable `.blend` files under `Blender/`
- FBX exports under `Exports/Fbx/`
- mesh JSON under `Exports/Meshes/`
- Luau mesh modules under `Roblox/src/Shared/Assets/Meshes/`
- `ASSET_MANIFEST.json`

## Build the place

```bat
cd Roblox
rojo build default.project.json -o Places/Buplix.rbxlx
```

Open `Places/Buplix.rbxlx` in Roblox Studio after signing in.

In Experience Settings, enable Mesh / Image APIs. EditableMesh and EditableImage are required to display the original generated meshes.

Set the place's maximum player count to 2.

## Run logic tests

```bat
cd Roblox
lune run Tests/run.luau
```

## Controls

- Mouse look is locked in first person.
- Left Alt frees or relocks the cursor so the order pad and scale buttons can be clicked.
- E uses the station or item under the crosshair.
- Clock in at the time clock to start a customer.

## Import note

The FBX files are the Studio import path for a published experience. The current place builds visuals at runtime from the generated mesh modules, so a local playtest does not require uploading those meshes first. Runtime EditableMesh content is not a substitute for a later Studio import if the experience is published.
