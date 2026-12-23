# Known issues

- Roblox Studio on this Mac stops at sign-in, so the place has not been played in Studio.
- The previous deli review scene duplicated every improved equipment mesh at each station. That scene has been rebuilt.
- Runtime mesh display depends on EditableMesh and EditableImage. Those APIs must be allowed in experience settings.
- The Rojo project does not reliably set MaxPlayers. Set the place limit to 2 in Studio.
- The first customer loop only prepares a standard Buplix turkey sub. Other catalog items are data, not yet station gameplay.
- Condiment bottles, toasting, online orders, sanitation, shifts beyond clock-in, and employee progression are not implemented.
- Generated slicers, scale, counters, hands, and customers are original but still simplified. They are not final art.
- Preview renders depend on Blender Cycles and may be incomplete if a render fails.
- No audio has been authored yet.
- Persistence and DataStores are not implemented.
