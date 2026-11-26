---
name: image-preview
description: Show images (Matplotlib plots, screenshots, rendered figures, GIFs) in a sized Herdr pane instead of dumping escape codes into agent output. Use whenever you generate or need to inspect an image file.
---

# Image preview

Inside Herdr (`HERDR_ENV=1`) use the helper; never print image escape sequences into your own output.

```bash
herdr-image-pane plot.png        # one image
herdr-image-pane fig/*.png       # batch -> one montage grid
```

- Reuses one pane named `images` per tab; creates it on first use.
- The pane runs an interactive viewer. The user can press `+`/`-` to zoom, arrows or `hjkl` to pan, `0` to reset, `n`/`p` to step through a batch, and `q` to quit. Tell the user these keys when you first show an image.
- Batches open on a montage grid (up to 4 columns, built with ImageMagick `montage` under `~/.cache/herdr-image-pane/`); `n`/`p` step from the grid through each image.
- Calling the helper again while the viewer is open replaces what it shows (within a second); never type into that pane yourself.
- The viewer re-fits after a pane resize.
- Prints the pane ID; mention that pane to the user.

## Zoom in on details

```bash
herdr-image-pane --zoom 3 plot.png          # start on the middle third
herdr-image-pane --zoom 4@0.8,0.2 plot.png  # 1/4 of each side, centred 80% across, 20% down
herdr-image-pane --max plot.png             # image pane fills the whole tab
```

- `X,Y` are fractions of the width and height from the top-left corner (default `0.5,0.5`). The box stays inside the image.
- Use this when the user asks to zoom in (for example "top right legend" is about `--zoom 3@0.85,0.15`), or to read small text, legends and tick labels yourself.
- `--max` uses Herdr's pane zoom. The user (or `herdr pane zoom --off <pane>`) toggles it back.

Renderer is `chafa -f kitty`. Do **not** use `kitten icat --place`/`--fit` inside Herdr: it needs the terminal's cell pixel size, and Herdr does not answer that query (`Terminal does not support reporting screen sizes in pixels`).

Requirements: `chafa` (plus ImageMagick for batches and zooming; without it the viewer shows whole images only) and `python3`. Hosts synced with `dotsync` link the helper to `~/.local/bin/herdr-image-pane`; use that path when it is not on `PATH`.

Outside Herdr, `chafa -f kitty -s 80x40 path.png` on a real terminal, or hand the path to the user.
