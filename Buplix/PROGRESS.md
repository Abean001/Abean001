# Progress

Updated: 2026-12-22 evening, America/New_York.

## Current task

Establish the Buplix project, generate the first original assets, and implement one turkey-order loop.

## Completed

- Inspected the Windows environment. Blender was missing and was installed as a verified portable 5.3.1 build. Rojo, Lune, and Roblox Studio were installed.
- Created the `Buplix` project layout.
- Wrote shared databases for breads, meats, cheeses, toppings, condiments, and signature recipes.
- Implemented slicer, scale, sandwich, inventory, dialogue, and order-evaluation logic.
- Generated 41 original meshes from Blender Python, with textures, blend sources, FBX exports, and Luau mesh modules.
- Built `Roblox/Places/Buplix.rbxlx` with Rojo.
- Ran headless logic tests: 34 passed, 0 failed.

## Integration status

The Rojo place builds. Studio playtesting is blocked because Roblox Studio requires an account sign-in on this machine. No Studio gameplay result is claimed.

## Testing status

- Shared Luau logic: PASS
- Studio playtest: BLOCKED
- Two-player sync: NOT RUN

## Issues

- Studio sign-in is required before a playtest.
- Many generated environment and character meshes are still early constructed models and need a further modeling pass.
- The playable loop currently stocks Buplix oven-roasted turkey, white American cheese, white bread, lettuce, and tomato.

## Next

- Playtest in Studio after sign-in and fix runtime errors.
- Expand the physical loop to Boar's Crown turkey, the other breads, cheese choices, and condiment bottles.
- Replace early blockout equipment and characters with more detailed original models.
