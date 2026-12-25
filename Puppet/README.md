# Puppet

Moves flat drawn characters by bending jointed shapes, so they are smooth at any frame rate. There are no sprite sheets. The package has no graphics code: it turns a rig and some clips into triangles and key lines for the renderer.

A character is one JSON file, `App/Resources/Rigs/<name>.json`.

## Coordinates

- Drawing units, x right, y **down**, facing **right**. The origin is on the ground between the feet, so everything above ground has negative y.
- `unitsPerTile` sets the size. The heroine's collision box is 0.68 tiles wide and 0.88 tall; hair, pickaxe and lantern may stick out.
- Angles are in degrees. Positive turns clockwise on screen.
- A bone points along its own +x axis and is `length` long.

## File

```json
{
  "unitsPerTile": 500,
  "bones": [
    {"name": "hips", "x": 0, "y": -190, "angle": -90, "length": 60},
    {"name": "chest", "parent": "hips", "x": 60, "y": 0, "angle": 4, "length": 90}
  ],
  "parts": [
    {
      "name": "jacket", "color": "coat",
      "vertices": [[-40, -300], [40, -300], [44, -180]],
      "triangles": [0, 1, 2],
      "weights": [[["chest", 1]], [["chest", 1]], [["hips", 0.5], ["chest", 0.5]]],
      "lines": [{"points": [0, 1, 2], "closed": true, "width": 1}]
    },
    {"name": "eye shut", "group": "eyes", "option": "shut", "...": "..."}
  ],
  "springs": [
    {"bones": ["hair1", "hair2", "hair3"], "stiffness": 90, "damping": 7, "gravity": 600, "wind": 1}
  ],
  "clips": {
    "run": {
      "duration": 0.6, "loops": true,
      "bones": {"hips": {"angle": [[0, 0], [0.3, 5]], "y": [[0, 0], [0.15, -8]]}},
      "shows": {"eyes": [[0, "open"]]},
      "marks": [[0.1, "step"], [0.4, "step"]]
    }
  }
}
```

- **bones**: parents come before their children. `x`, `y` and `angle` are measured from the parent. The rest pose is the pose the vertices are drawn in.
- **parts**: listed back to front. Vertices are in rest-pose drawing units. Each part is filled, then its lines are drawn, so parts in front hide lines behind. Put enough vertices near a joint for it to bend smoothly.
- **color**: a palette name, as in `Art/styles/draw.py`. Names starting `glow` give off light.
- **lines**: key lines along the part's own vertices, or along extra vertices that no triangle uses. `width` is a multiple of the style's line thickness. The renderer sets the real thickness in points, so it is the same on both Duo screens.
- **group/option**: shows one option of a group at a time, for blinking or a changed mouth. The first option listed is the default.
- **springs**: a chain that swings by itself, for hair, sash ends, a lantern or a tail. Clips can still pose it; the spring chases that pose. `stiffness` is the pull toward the pose, `gravity` is in units per second squared, and `wind` is how much wind it feels.
- **clips**: values are **added** to the rest pose, except `scaleX` and `scaleY`, which multiply it. Keys are `[seconds, value]`, joined by smooth curves. For a looping clip, leave out the last key when it repeats the first.
- **marks**: moments the game needs, such as `step` or `strike`.

## Layers

Clips play on numbered layers. A higher layer replaces only the bones and groups that it has keys for, so `dig` can move the arms while `run` moves the legs, and `blink` can touch only the eyes. Changes cross-fade.
