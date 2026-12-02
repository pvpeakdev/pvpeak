# PVPEAK

A PvP climbing race for Roblox. First to the peak wins, and everyone else is in your way.

## Open it
1. Double-click `PVPEAK.rbxlx` (or in Roblox Studio: File → Open from File).
2. Press **Play**. The mountain builds itself in a few seconds, then a round starts after the intermission.
3. To publish: File → Publish to Roblox.

To test PvP with fake players: Test tab → Clients and Servers → 2 players → Start.

## Controls
| Key | Action |
| --- | --- |
| SPACE near a wall | Grab the wall |
| SPACE while climbing | Lunge upward (costs stamina) |
| WASD | Walk, or climb while on a wall; push up at the top to mantle onto the ledge |
| C | Let go of the wall |
| SHIFT | Sprint |
| F | Shove the player in front of you |
| E | Pick up items |
| Click | Use the equipped item (1-6 to switch) |

## How it works
- **Stamina bar**: drains while climbing, sprinting and jumping. Injury (red), hunger (yellow) and cold (blue) eat into its maximum. If they fill the whole bar, you collapse and respawn at your last campfire.
- **Zones**: The Shore → The Tangle (thorns) → The Frostline (cold, ice walls, wind gusts) → The Ashen Caldera (lava, eruptions) → The Peak.
- **New mountain every day**: the layout is seeded by the date. Set `Config.DailyMap = false` to keep one layout.
- **Items**: Ice Pick, Slingshot, Gale Horn, Grease Jar, Bear Trap, Boulder, Slick Peel, Rope, Piton, plus food and medicine.

## Tuning
Everything balance-related lives in `ReplicatedStorage > Shared > Config` (stamina, round times, hunger and cold rates). Zone moods (lighting, fog, colors, weather) are in `Shared > Zones`. Item spawn chances are at the top of `ServerScriptService > Server > Items`.

Ambient sound slots are in `Config.Sounds`. Paste free audio ids from the Creator Store, e.g. `"rbxassetid://123456"`.

## Using Rojo later (optional)
The `src` folder plus `default.project.json` is a standard Rojo project. Install Rojo, run `rojo serve` in this folder and connect the Rojo plugin in Studio. Files in `src` then sync live.
