# Local Studio import

This workflow is for a computer where Roblox Studio is signed in. It does not publish the experience.

Roblox stores custom mesh data as uploaded mesh assets. Studio on the development machine used for this project cannot finish that sign-in, so the `.rbxlx` built by Rojo contains scripts and data, not the imported MeshParts.

## Steps

1. Open `Roblox/Places/Buplix.rbxlx` in signed-in Roblox Studio.
2. Choose **File → Import**.
3. Select every file in `Exports/Fbx`.
4. Set **Scale Unit** to **Meters**, turn **Anchored** on, and leave **Add to Workspace** on.
5. Click **Import**. Mesh data is uploaded to the signed-in account so the MeshParts remain after the place is saved. This is not a public experience publish.
6. Open **View → Command Bar**.
7. Paste the contents of `Studio/PrepareDeli.luau` and run it.
8. Confirm **Workspace → BuplixDeli** contains **Environment**, **Equipment**, and **Stations**.
9. Save the place locally with **File → Save to File**.
10. Press **Play** only after those folders exist.

`PrepareDeli.luau` reads the placement list in `Roblox/src/Shared/Config/PlacementManifest.luau` if that module is present in the place. Positions and yaw values in that module are the intended edit-mode layout.

## What still needs Studio

- Mesh import and upload
- Seeing the deli in Edit mode
- Playtesting movement, slicing, weighing, and customer handoff
- Any later public publish, which should stay off unless explicitly requested
