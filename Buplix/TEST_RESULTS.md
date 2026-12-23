# Test results

Date: 2026-12-22.

Machine: macOS 26.6.2, Apple silicon (arm64), Apple M5 Pro (Virtual), 10 GB RAM.

Headless command:

```bash
cd Buplix/Roblox
lune run Tests/run.luau
```

Result: 35 passed, 0 failed.

Rojo build of `Places/Buplix.rbxlx` succeeded after the deli scene rebuild.

Blender 5.3.1 rebuilt `Blender/Environment/deli_review_scene.blend` and wrote new review renders in `Renders/Deli/`.

| Scenario | Result | Notes |
| --- | --- | --- |
| Solo employee completes a turkey sandwich | NOT RUN | Studio sign-in blocked the playtest |
| Customer chooses Buplix | NOT RUN | Studio playtest blocked |
| Customer chooses Boar's Crown | NOT RUN | Premium loaf is generated, but the playable loop currently serves Buplix turkey |
| Customer asks about brand differences | PASS | Covered by the dialogue unit test |
| Customer requests Soft Sub Roll | NOT RUN | Bread choice is not in the first station loop |
| Customer changes bread selection | NOT RUN | |
| Customer changes cheese selection | NOT RUN | |
| Customer requests no cheese | NOT RUN | |
| Customer requests double meat | NOT RUN | Evaluation supports the flag; gameplay does not expose it yet |
| Customer requests light mayonnaise | NOT RUN | Condiment bottles are not implemented |
| Customer requests extra vegetables | NOT RUN | |
| Customer requests toppings on one half | NOT RUN | |
| Employee selects incorrect meat | NOT RUN | |
| Employee uses incorrect product code | PASS | Unknown PLU is rejected by scale logic |
| Employee forgets to tare scale | PASS | Scale logic rejects print without tare |
| Scale runs out of labels | PASS | Empty roll blocks print |
| Employee replaces label roll | PASS | Roll replacement restores the label count |
| Employee removes excess meat | NOT RUN | |
| Meat loaf becomes depleted | PASS | Slicer shortens remaining product and refuses a slice when depleted logic is covered by remaining length |
| Employee restocks ingredients | NOT RUN | |
| Employee prepares chicken tender sub | NOT RUN | |
| Employee prepares toasted sandwich | NOT RUN | |
| Employee over-toasts sandwich | NOT RUN | |
| Customer changes their mind | NOT RUN | |
| Customer orders multiple sandwiches | NOT RUN | |
| Customer leaves the queue | NOT RUN | |
| Employee receives an online order | NOT RUN | |
| Two employees operate separate stations | NOT RUN | |
| Two employees attempt the same machine | NOT RUN | |
| Employee disconnects during preparation | NOT RUN | Disconnect releases a held item in server code; not playtested |
| Remaining employee completes active order | NOT RUN | |
| Employee finishes closing duties | NOT RUN | |
| Employee clocks out | NOT RUN | Clock interaction exists in server code; not playtested |
| Saved progression reloads | NOT RUN | |
| Extended gameplay does not leak objects | NOT RUN | |
| Mobile interactions remain usable | NOT RUN | |
| No unapproved external assets exist | PASS | Asset generator uses only original constructed meshes and procedural textures. No Toolbox or downloaded models were added. |
| Deli review scene object isolation | PASS | Each equipment `.blend` now contains one mesh. The rebuilt review scene no longer stacks eight copies of every counter asset. |

Studio scenarios stay NOT RUN or BLOCKED until the place can be opened after sign-in. Gameplay was not tested in Studio on this machine.
