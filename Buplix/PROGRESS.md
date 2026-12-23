# Progress

Updated: 2026-12-22 evening, America/New_York.

## Current task

Continue the Buplix deli on this Mac, keep the existing project files, and prepare the place for a signed-in Studio playtest.

## Completed

- Inspected this Mac: macOS 26.6.2, arm64, Apple M5 Pro (Virtual), 10 GB RAM, Apple paravirtual GPU, graphical desktop available.
- Installed Roblox Studio from the official Roblox download host, plus Blender 5.3.1, Rojo 7.8.1, and Lune 0.11.2.
- Launched Studio. It opened to the official Sign in screen.
- Rebuilt the deli review scene so each equipment blend stores one mesh.
- Re-rendered the deli review views and moved the scale and toaster onto the counter.
- Added Luau mesh modules for the bread rack, display case, sneeze guard, and toaster.
- Ran headless logic tests: 35 passed, 0 failed.
- Rebuilt `Roblox/Places/Buplix.rbxlx` with Rojo.

## Integration status

The Rojo place builds. Studio playtesting is blocked because Roblox Studio requires an account sign-in on this machine. No Studio gameplay result is claimed.

## Testing status

- Shared Luau logic: PASS
- Blender review scene rebuild: PASS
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
