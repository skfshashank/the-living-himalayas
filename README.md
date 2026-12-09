# The Living Himalayas

A generative, animated 3D Himalayan landscape built with [Processing 4](https://processing.org) (Java mode, P3D).
Every seed grows a new mountain range, river, forest, monastery, village and weather system. The art style never changes.

![hero](docs/hero.jpg)

![a morning in motion](docs/demo.gif)

**[Watch the full 58-second demo reel](https://github.com/skfshashank/the-living-himalayas/releases/download/v1.0/TheLivingHimalayas-demo.mp4)** (dawn to night across five generated landscapes).

> **Creative direction.** A cinematic, painterly Himalayan landscape that feels like a scene from a travel film.
> A landscape generator, not a static mountain drawing: each generation has a different range, forest distribution,
> river path and weather, while preserving a consistent artistic style.

Made for a generative-art challenge: *describe art in natural language, generate it with Processing.*

## Run it

1. Install Processing 4.x.
2. Open `TheLivingHimalayas3D.pde` and press **Run**.

Or from a terminal: `/Applications/Processing.app/Contents/MacOS/Processing cli --sketch=$PWD --run`

On a slow GPU, run at 1x pixel density: `HIMALAYAS_DPI=1` (set before launching from the terminal).

## Controls

| Key | Action |
| --- | --- |
| `N` or click | New landscape (cinematic dissolve; curated seeds first, then random) |
| `W` | Cycle weather: clear, clouds, mist, snowfall |
| `Space` | Pause or resume time |
| `←` `→` | Scrub time by half an hour |
| `↑` `↓` | Faster or slower days (default: one day is about 100 s) |
| `1` `2` `3` `4` | Jump to dawn, day, sunset, night |
| `C` | Camera drift on or off (mouse also gives parallax) |
| `L` | Cinematic letterbox |
| `H` / `?` | Hide interface / show help |
| `S` | Save a PNG to `exports/` (full retina resolution) |
| `R` | Record frames to `frames/` as JPG (fixed 30 fps timestep) |

## What makes a landscape

Each seed (see `newScene` in the main tab) decides:

- **Mountains**: peak heights and widths, a tallest *focal summit* placed on a third of the frame, snow line, strata-banded rock.
- **River**: a meandering channel carved into the terrain, with sky reflection and sun or moon glitter.
- **Forest**: conifer stands by altitude, slope and noise, with golden larches as colour accents.
- **Monastery**: a gompa levelled onto a terrace beneath the summit; a village on the river bank; lamps that light at dusk.
- **Weather**: clear, cloudy, misty or snowing. Snow blankets the ground; mist fills the valley.
- **Foreground**: a cairn and prayer-flag line that leads the eye up toward the summit.

Same seed, same landscape. The style layer (palette, fog, lighting, grain) is shared by all of them.

## What is alive

- A continuous day cycle: sky gradient, sun and moon arcs, stars, a milky way and meteors, god rays, alpenglow.
- Soft, moving shadows from the sun; atmospheric perspective (far ranges fade into the horizon colour).
- Cloud decks, valley mist drifting in the river corridor, snow plumes blowing off the summits.
- Griffon vultures soaring and banking on thermals; prayer flags rippling in the wind; flickering lamps.
- A gentle camera drift with mouse parallax; film grain and vignette.

## How it is built

| Tab | Responsibility |
| --- | --- |
| `TheLivingHimalayas3D.pde` | Main loop, scene generation, dissolves, input, reel and gallery modes |
| `Terrain3D.pde` | Heightfield, river carve, facet baking, painterly materials, soft shadows, water |
| `Sky.pde` | Time-of-day key frames, lighting, fog, stars, sun, moon, god rays |
| `Atmosphere.pde` | Generated sprites, clouds, mist, spindrift, snowfall |
| `Forest.pde` | Tree placement and retained tree geometry |
| `Structures.pde` | Monastery, village, cairn, prayer flags, lamps |
| `Wildlife.pde` | Birds |
| `PostFX.pde` | Vignette, grain, letterbox, title cards, HUD |

Performance notes: terrain and trees are retained `PShape` geometry on the GPU, and only vertex colours are refreshed (on
alternate frames). Material colours are baked once per seed. `exp()` in the hot path is replaced with look-up tables.
Shadows are ray-marched on the heightfield, one fifth of the triangles per frame. About 54 fps on an Apple-silicon laptop
at retina resolution.

## Gallery and demo tooling

Render stills headlessly: `HIMALAYAS_SHOT="seed:weather:hour:/path/out.png;..."` (weather `-1` keeps the seed's own weather).

Render a scripted reel: `HIMALAYAS_REEL="seed:weather:hour:speed:seconds;..." HIMALAYAS_OUT=/path/frames`, then encode with ffmpeg:
`ffmpeg -framerate 30 -i frames/f-%05d.jpg -c:v libx264 -pix_fmt yuv420p -crf 18 demo.mp4`

## Gallery

| | |
| --- | --- |
| ![](docs/gallery-1.jpg) | ![](docs/gallery-2.jpg) |
| ![](docs/gallery-3.jpg) | ![](docs/gallery-4.jpg) |
