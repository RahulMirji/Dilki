# Design frame renderer (SVG to PNG)

This folder also holds `export_art.py` (art assets), `gen_icons.py` (icon geometry),
`audit_tokens.mjs` (token audit) and `region_offsets.py` (shift finder); each documents itself in
its header, and `apps/mobile/README.md` lists them. This file covers `render_frames.mjs`.

Renders the 512 SVG design frames in `docs/design_tasks/frndu-design/design/` to PNG with headless
Chrome. Offline, deterministic, zero npm dependencies. The PNGs are the "expected" images for the
Flutter golden / parity tests.

Needs Node 18+ (tested on 22) and Google Chrome. The macOS default path is used; set `CHROME_BIN` for
anything else. Run from `apps/mobile` (any directory works, default paths are anchored to the script).

```sh
node tool/design/render_frames.mjs                        # all 512 frames -> build/parity/expected/*.png
node tool/design/render_frames.mjs --only 02 03A 06.1     # by screen id
node tool/design/render_frames.mjs --only 02_Phone-Input_Empty --force
node tool/design/render_frames.mjs --list --only 00C      # just list the matching frames
node tool/design/render_frames.mjs --scale 2 --out /tmp/x # 390x844 -> 780x1688
```

Output is flat: `<out>/<svg basename>.png`. Default size is 3x, so `390x844` becomes `1170x2532` (the three
`00_Components` sheets are 1240x1274, 1240x1400 and 1000x1480 and follow their own `width`/`height`).
`build/` is git-ignored. Exit code: 0 ok, 1 if any frame failed, 2 for usage or setup errors.
The last line is always `rendered N, skipped N, failed N in T.Ts`.

## Options

| Flag | Default | |
|---|---|---|
| `--design-dir DIR` | `<repo>/docs/design_tasks/frndu-design/design` | one sub-folder per screen; `_*` folders are ignored |
| `--out DIR` | `apps/mobile/build/parity/expected` | |
| `--scale N` | `3` | device scale factor, 0.25 to 8 |
| `--jobs N` | `4` | parallel Chrome processes |
| `--only SEL ...` | all | see below |
| `--list` | | print the matching frame names and exit |
| `--force` | | re-render even if the PNG is up to date |
| `--quiet` | | only failures and the summary line |
| `--img-dir DIR` | `<design-dir>/../img` | local copies of the photos |
| `--fonts-dir DIR` | `apps/mobile/assets/fonts` | the 8 bundled TTFs |
| `--budget MS` | `3000` | Chrome `--virtual-time-budget` (virtual time, costs no real time) |
| `--timeout SEC` | `120` | kill a Chrome run after this long |
| `--retries N` | `1` | extra attempts per failed frame |
| `--no-selfcheck` | | skip the in-page "bundled fonts loaded" check |
| `--transparent` | | keep the alpha channel (RGBA PNG) instead of compositing on white; used by `export_art.py` for the art assets |
| `--debug` | | keep each run's temp page and profile, print the Chrome command line and log |

`--only` takes one or more selectors (space or comma separated, or repeat the flag). Each selector is a
screen id as in the design README (`02`, `03A`, `06.1`, `00C` = `00_Components`, `00` = `00_App-Shell`;
exact, so `03` does not include `03A`), a folder name (`02_Phone-Input`), or a frame name prefix
(`02_Phone-Input_Empty`). A prefix can match more than one frame (`06_Basic-Profile_Ready` also matches
`..._Ready-Top`); add `.svg` to select exactly one. A selector that matches nothing is an error.
A frame is skipped when its PNG exists, is a valid PNG of the expected pixel size and is not older than
its SVG. After changing fonts, photos, Chrome or flags, use `--force`.

## What it does

1. Reads the SVG, removes the Google Fonts `@import`, rewrites `https://frndu-prototype.vercel.app/img/`
   to the local `file://` photo directory.
2. Writes a temp HTML page (in `os.tmpdir()`) with `@font-face` rules for Plus Jakarta Sans and Noto Sans
   Devanagari (400/500/600/700, `file://` TTFs from `assets/fonts`) and the SVG inlined at the page
   origin, margin 0, natural size. Inline, not `<img>`, because SVG-as-image cannot load fonts or photos.
3. Runs `Chrome --headless=new ... --screenshot` with a fresh temp profile, up to `--jobs` at a time.
4. Checks the PNG header: exact `(w*scale) x (h*scale)` pixels, complete file. Only then is it moved into
   the output directory, so a failed run never leaves a wrong or partial PNG behind. Temp pages and
   profiles are always removed (also on Ctrl-C).

## Chrome flags

| Flag | Why |
|---|---|
| `--disable-gpu` | Matters most. With GPU raster about 56% of the pixels of `13_Home-Feed_Default` differ (small steps in blurs, different edge AA), and they would differ per GPU. Software raster is hardware independent. |
| `--force-device-scale-factor`, `--window-size` | Exact output size. Without `--window-size` Chrome returns a 1500x39 screenshot. With both set, the viewport is exactly the SVG size, no browser UI in the shot. |
| `--host-resolver-rules=MAP * ~NOTFOUND` | Offline guarantee: every host name fails to resolve. The page also carries a CSP that only allows `file:`/`data:` resources, so anything that tries to go online fails the frame. |
| `--allow-file-access-from-files`, `--virtual-time-budget`, `--run-all-compositor-stages-before-draw`, `--font-render-hinting=none`, `--disable-lcd-text`, `--hide-scrollbars`, `--no-sandbox`, `--force-color-profile=srgb` | Did not change a single byte on Chrome 155 / macOS when removed one by one. Kept as guards: other Chrome versions or OSes treat `file://` fonts as cross-origin, hint glyphs or use LCD text, and a slow machine needs the virtual-time wait for fonts and photos. |

## Determinism and offline

- Same machine, same Chrome, same inputs: byte-identical PNGs (checked with `cmp`: run vs run,
  `--jobs 1` vs `--jobs 4`, idle machine vs load average above 70). Not guaranteed across OS or Chrome
  versions (font rasterizer, blur implementation). The Chrome version is printed at the start of a run;
  regenerate the PNGs when it changes.
- Fonts: only the bundled TTFs are used (no `local()` sources). Every glyph used in the 512 frames is in
  them. A page script waits for the font set and logs which faces loaded; the tool fails the frame if a
  face errored or the family used by the text did not load, instead of silently writing a system-font
  render. The same check fails frames whose photos or other resources are blocked by the CSP.
- Offline: the whole 512-frame set also renders, byte-identical, inside a macOS sandbox that denies all
  outbound IP traffic. Chrome itself still tries to reach Google services (update, variations) at startup;
  those fail at name resolution and no packet leaves the machine.

## Known limits

- Chrome is not Flutter. Expect small differences against a Flutter render: glyph anti-aliasing and
  weight (macOS font smoothing), glyph positioning, underline position, `fi` ligatures, blur and drop
  shadow edges (SVG `stdDeviation` vs Flutter blur sigma/radius), photo resampling. Compare with a
  tolerance, not for exact equality.
- Static frames only. Output is RGB (no alpha channel), composited on white; every frame paints an
  opaque background anyway. `--transparent` keeps the alpha channel (art assets).
- A glyph that is not in the bundled fonts would fall back along the SVG font stack
  (`Inter, system-ui, ...`), which depends on the machine.
- Speed: about 0.5 to 0.9 s per frame on an idle 10-core Mac (a Chrome start per frame), 217 s for all
  512 frames with `--jobs 4` while the machine was busy. Each Chrome runs several raster threads, so more
  jobs help little; on a busy or low-memory machine lower `--jobs`.
- Chrome's `ProcessSingleton` leaves a few bytes in the temp dir if a run is killed (timeout, Ctrl-C).
