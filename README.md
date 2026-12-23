# Zooom Updated

Unofficial fork of [Zooom](https://mods.factorio.com/mod/Zooom) by Kuxynator, updated for Factorio 2.1. Unlicense, like the original.

A small mod that expands zoom limits and brings back the pre-2.0 era, before everything got limited.  
Just install and zooom.

## Description

This mod extends the zoom range in the world view, allowing you to see more of the world. It smoothly zooms into the schematic map view (like in 1.1), without switching to remote view. The remote view is left unchanged to preserve the default behavior.

## Effects

- Extra zoom range in world view
- Zoom smoothly into chart view (like in 1.1), without switching to remote view
- Applied automatically to the character controller. Editor, god and spectator can be set manually with `current-only`.
- If you __want more__, take a look at [Zooming Reinvented](https://mods.factorio.com/mod/Kux-ZoomRunning)

## Configuration

To avoid the creation of countless forks that only set different values, the "no config" concept has been removed, and a `/zooom` command was introduced instead. This can be used to change most values.  
Use `/zooom help` to get an overview, or open the Zooom page in [Informatron](https://mods.factorio.com/mod/informatron) if you have it installed.

## Technical

Automatically applied to controller: character (manually: editor, god, spectator)
```
closest = { zoom = 6 },
furthest_game_view = { zoom = 0.21 },
furthest = { zoom = 1/256 }
```
The remote controller remains intentionally unchanged to preserve the default behavior.

## Uninstallation

Factorio remembers zoom limits per controller type, so the extended limits stay in a save after the mod is removed. Run `/zooom shutdown` before removing Zooom Updated: the character controller's limits are reset once, the next time it is used.

If Zooom Updated has already been uninstalled, the default values can be restored with `/c game.player.set_zoom_limits(defines.controllers.character, {})`.

## Terminology
|Term|Description |
|---|----|
|world view | The view showing full visual detail of the world: entities, terrain, animations |
|chart view | The schematic map view: shows icons, connections, coverage, but not visual world detail.|
|game view | The default view when controlling the player character. Technically: character-controller. Other controllers like editor, god, and spectator use similar views but are distinct internally.|
|remote view | A view of a distant location without moving your character. Technically: remote-controller. Depending on the zoom level, it switches between world view and chart view.
|map view| Ambiguous term: often refers to chart view, but sometimes means remote view depending on context.

## Credits
Kuxynator for the original Zooom.  
Big thanks to the Wube devs for finally making it configurable again!