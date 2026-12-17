# Module 4 — Animation, Kinematics & Game Engine (Pusaka3D Temple Tour)

> **Course:** *Grafika Komputer / Computer Graphics* (`25MP7716G030`) · S1 Informatika Semester 5, Universitas Muhammadiyah Surabaya  
> **Companion:** `../../Module4_EN.tex` · **Track:** Feeds the capstone game track  
> **Live WebGL2 Demo (Vercel):** **<https://animation-kinematics-and-game-engine.vercel.app>**

An interactive 3D kinematics, spline-camera, and character animation showcase built **twice** for exact mathematical reconciliation:
1. **Pure Python Standard Library** (`fk.py`, `ik.py`, `spline.py`, `quaternion.py`, `foot_slide_bug.py`) — built from first principles with zero external math/animation libraries (`101` automated assertions passing).
2. **Godot 4.8 (`godot_project/` + `web/`)** — reproducing the identical formulas and numbers in GDScript, expanded with a rigged CC0 character (`FarmerRig`), a custom Module 3 textured landmark (**Jam Gadang**), a forced Euler-vs-Quaternion spine test, and a live single-threaded WebGL2 export.

---

## Live Demo & Interactive Controls (`Main.tscn`)

Open the live build at **<https://animation-kinematics-and-game-engine.vercel.app>** (or run locally from `web/` / `godot_project/`), click the canvas once to focus, and use the hotkeys below:

| Key | Node | Action |
|---|---|---|
| `[C]` | `CameraPath` / `OverviewCamera` | Toggle between **PathCamera** (Catmull–Rom flyover looking at `(0,2,0)`) and **OverviewCamera** |
| `[Space]` | `Arm` | Toggle 2-bone planar arm between **FK** (`30 deg, 60 deg`) and **IK** (`target = (4, 1)`) |
| `[F]` | `Walker` | Toggle stick-figure walker between **Synced dynamic stride** (`slide = 0.000 m`) and **Buggy constant speed** (`1.5 m/s`) |
| `[W]` | `FarmerRig` | Toggle rigged CC0 Farmer between **`CharacterArmature\|Walk`** (ping-pong along spline tour) and **`CharacterArmature\|Idle`** |
| `[T]` | `FarmerRig` (`Torso`, idx `4`) | Cycle spine test: **`Tour`** → **`Euler YXZ (pitch=90 deg LOCKED)`** → **`Quaternion Slerp (pitch=90 deg, smooth lateral tilt)`** |
| `[B]` | `JamGadang` / `TempleBlockout` | Toggle center landmark between **Jam Gadang (Module 3)** and **TempleBlockout (Starter)** |

### Web Export (`web/`)

- **Live Hosting (Vercel):** <https://animation-kinematics-and-game-engine.vercel.app>
- **Preset (`godot_project/export_presets.cfg`):** `Web` preset targeting `../web/index.html` with `renderer/rendering_method.web="gl_compatibility"`, `variant/thread_support=false` (single-threaded for static hosting without COOP/COEP headers), and `include_filter="*.json"` (ensuring `res://data/camera_path.json` is packed).
- **Serve Locally:**
  ```bash
  python -m http.server 8000 --directory web
  # Open http://localhost:8000/
  ```

---

## Rules & Conventions

- **Pure Python Standard Library Only:** `fk.py`, `ik.py`, `spline.py`, `quaternion.py`, `foot_slide_bug.py`, and `tests.py` use only Python stdlib (`math`, `json`, `dataclasses`, etc.) — no `numpy`, `scipy`, or external animation libraries.
- **Chain & Angle Conventions** *(pinned at the top of `fk.py`)*:
  - A kinematic chain is a list of `(length, local_angle_deg)` pairs.
  - `local_angle_deg` is relative to the **parent** link's direction (composing a chain sums angles, the 2D analogue of a `Node3D` hierarchy in Godot).
  - Public APIs use **degrees** everywhere (converted to radians internally) so running-example numbers match without unit slips.
- **Path Data Parity:** `data/camera_path.json` and `godot_project/data/camera_path.json` store the exact same 5 semicircular control points (`r = 8, y = 3`) because `res://../` sits outside the Godot project boundary.

---

## Quick Start

### Python Modules & Verification Suite

```bash
python fk.py                # E1: 2-bone arm + personal 2-bone & 3-bone right-arm FK
python ik.py                # E2: solve target (4,1), verify via FK, elbow-up & elbow-down branches
python spline.py            # E3: Catmull-Rom q(0.5), camera_path.json (41 pts), custom 4-pt spline
python quaternion.py        # E4: slerp 40%, gimbal-lock Rz*Ry*Rx vs Rx*Rz*Ry invariance
python foot_slide_bug.py    # diagnose-and-fix: buggy (2.5 m gap) vs synced_speed() & dynamic stride (0 m)
python tests.py             # -> ALL CHECKS PASSED (101 ok; 40 baseline + 61 Lab 1-2 assertions)
```

### Godot 4.8 Project (`godot_project/`)

Open `godot_project/project.godot` in **Godot 4.8-stable** and press **F5** (or run headless):

```powershell
Godot_v4.8-stable_win64_console.exe --headless --path godot_project --quit-after 60
```

---

## Repository Structure & Unit Table

### Python From-Scratch Core

| File | Job | Reproduces / Verifies |
|---|---|---|
| `fk.py` | Forward kinematics for an n-bone planar chain | E1 (`shoulder/elbow/hand`) + Lab 1–2 personal right-arm 2-bone & 3-bone chains |
| `ik.py` | Analytic 2-bone IK (law of cosines) + `UnreachableTarget` + elbow-up/down branches | E2 (`target (4,1)` → `-13.18°, 70.53°`) + Lab 2.4 branch comparison |
| `spline.py` | Uniform Catmull–Rom (`tau = 0.5`) + clamped-end sampler + JSON loader | E3 (`q(0.5) = (3,1)`), `camera_path.json` (41 samples), Lab 2 custom 4-pt spline |
| `quaternion.py` | Quaternion construction, short-path `slerp`, axis-angle, gimbal-lock matrix demos | E4 (`slerp(id, yaw90, 0.4) = 36°`), `RzRyRx` lock (`yaw=90°`), `RxRzRy` lock (`roll=90°`) |
| `foot_slide_bug.py` | Root-motion vs stride-rate mismatch diagnosis, `synced_speed()`, dynamic stride | Buggy (`1.5 m/s` → `2.5 m` gap) vs fixed (`0.0 m`) & mid-walk stride change |
| `data/camera_path.json` | 5 control points on semicircular flyover (`r = 8, y = 3`, `0°..180°`) | Case-study camera & tour trajectory |
| `tests.py` | Exact automated assertions for E1–E4 + Lab 1–2 extensions | `ALL CHECKS PASSED (101 ok)` (40 baseline + 61 extension checks) |

### Godot 4.8 Scene & Scripts (`godot_project/`)

| Script / Asset | Role in `scenes/Main.tscn` |
|---|---|
| `scripts/arm_kinematics.gd` | Interactive 2-bone FK/IK arm (`[Space]`) + Lab 2 3-bone FK readout & `Label3D` |
| `scripts/spline_camera.gd` | Hand-sampled Catmull–Rom `Path3D` (41 pts) + `look_at(0,2,0)` + `[C]` camera toggle |
| `scripts/foot_slide_demo.gd` | Stick-figure walker with footfall markers + mid-walk stride sync + `[F]` buggy toggle |
| `scripts/gimbal_lock_demo.gd` | Euler `ZYX` (`yaw=90°` locked, red) vs Quaternion `slerp` (`0..120°`, blue) cubes |
| `scripts/farmer_rig.gd` | CC0 `Farmer` (`62`-bone `Skeleton3D`), spline tour `[W]` & `Torso` Euler-vs-Quat test `[T]` |
| `scripts/jam_gadang_landmark.gd` | Module 3 **Jam Gadang** landmark (`4.0x`), ground plaza, tour dots, `[B]` toggle vs `TempleBlockout` |
| `scripts/temple_blockout.gd` | Procedural 4-tier + spire Pusaka3D stand-in blockout (`[B]` comparison target) |
| `export_presets.cfg` | Godot 4.8 `"Web"` export preset (`gl_compatibility`, no-threads, `*.json` included) |

---

## What `python tests.py` Asserts

- **E1 — FK:** shoulder `(0, 0)`, elbow `(2.598, 1.500)` at global `30°`, hand `(2.598, 3.500)` at global `90°` *(+ Lab 1/2 personal 2-bone & 3-bone right-arm FK checks)*.
- **E2 — IK:** target `(4, 1)`, lengths `3, 2` → `theta1 = -13.18°`, `theta2 = 70.53°` (and elbow-down `41.25°, -70.53°`); FK verification reproduces target to float precision; out-of-reach targets raise `UnreachableTarget` instead of silently clamping.
- **E3 — Catmull–Rom:** control points `(0,0),(2,0),(4,2),(6,2)` → `q(0.5) = (3.0, 1.0)`; `camera_path.json` has 5 points and clamped sampling starts/ends exactly at `(8,3,0)` and `(-8,3,0)` *(+ Lab 2 custom 4-point spline checks)*.
- **E4 — Quaternion & Gimbal Lock:** `slerp(identity, yaw90, 0.4) = (0.9511, 0, 0.3090, 0)` (`36°` about `+Y`); `t=0`/`t=1` return exact endpoints. Under `Rz @ Ry @ Rx`, `yaw = 90°` with constant `pitch - roll = 10°` produces bit-identical matrices (`~1e-16`), while under `Rx @ Rz @ Ry` the lock shifts to `roll = 90°` (middle axis).
- **Foot-Slide:** `1.5 m/s` vs `1.0 m/s` animation stride yields a monotonically growing `2.5 m` gap at `t = 5 s`; `synced_speed()` and `simulate_dynamic_stride()` maintain `0.0 m` slip at every sample even when stride changes mid-walk (`1.0 -> 1.6 m`).

---

## 3D Assets & Licenses

| Asset | File in Project | Author / Source | License | Notes |
|---|---|---|---|---|
| **Farmer** (rigged humanoid character) | `godot_project/assets/Farmer-by-Quaternius-7pn3R6hPvE.glb` | **Quaternius** via [Poly Pizza](https://poly.pizza/m/7pn3R6hPvE) | **CC0 1.0 Universal (Public Domain)** | 62-bone `Skeleton3D` (`Hips`, `Abdomen`, `Torso`, `Chest`, `Neck`, `Head`, arms, legs) and 24 animations (`Idle`, `Walk`, `Run`, `Wave`, etc.). |
| **Jam Gadang** (textured heritage tower) | `godot_project/assets/jam-gadang.obj`, `godot_project/assets/jam-gadang-tex.png` | **Student-authored (Module 3)** (`mymodel.obj` + `mytexture.ppm` converted to PNG) | **Course Repo / Student Original** | 590-triangle low-poly heritage tower + `1024x1024` texture atlas, scaled `4.0x` at origin (`6.5 m` tall); `[B]` toggles vs `TempleBlockout`. |

---

## Student Toolchain & Verification Log

### Toolchain

- **OS:** Microsoft Windows 11 Home (`10.0.26300`, Build `26300`, `x64`)
- **Python:** Python `3.12.0` (`.venv`, standard library only for core modules)
- **Godot 4:** Godot `4.8-stable` (`win64`, `4.8.stable.official.6b1d9928d`)
- **Date:** `2026-12-17`

### Verification Log (Baseline through Lab 3.5)

| Item | Status | Date | Toolchain |
|---|---|---|---|
| Baseline `python tests.py` | **ALL CHECKS PASSED (40 ok)** | 2026-12-17 | Windows 11 Home (Build 26300), Python 3.12.0 (`.venv`, stdlib only) |
| Lab 1.3 `fk.py` & `python tests.py` (personal 2-bone right arm) | **ALL CHECKS PASSED (48 ok)** | 2026-12-17 | Windows 11 Home (Build 26300), Python 3.12.0 (`.venv`, stdlib only) |
| Lab 2.1–2.4 Python suite (`fk`, `ik`, `spline`, `quaternion`, `foot_slide_bug`) & `godot_project/` (`Arm`, `GimbalLockDemo` ZYX, `Walker` dynamic stride) | **ALL CHECKS PASSED (101 ok)**; Godot 4.8 opens & runs `Main.tscn` with 0 errors/warnings (editor GUI + headless verified) | 2026-12-17 | Windows 11 Home (Build 26300), Python 3.12.0 (`.venv`, stdlib only), Godot 4.8-stable (win64) |
| Lab 3.1 Rigged character asset (`FarmerRig` via `Farmer-by-Quaternius-7pn3R6hPvE.glb`) | **Imported & runs cleanly** (`Skeleton3D` 62 bones, `Torso idx=4`, `CharacterArmature\|Idle`, 0 errors/warnings) | 2026-12-17 | Godot 4.8-stable (win64) |
| Lab 3.2 Interactive tour scene (`FarmerRig` spline walk + `JamGadang` Module 3 landmark) | **Assembled & runs cleanly** (`tour_len=24.86 m`, `Quaternion.slerp()` facing, `jam-gadang.obj` + `jam-gadang-tex.png` at `4.0x` scale, 0 errors/warnings) | 2026-12-17 | Godot 4.8-stable (win64) |
| Lab 3.3 Spine (`Torso`) Euler-vs-Quaternion prediction & forced test (`[T]`) | **Confirmed numerically & visually** (Euler `YXZ` @ `pitch=90 deg`: diff `~1.1e-8..2.3e-8` locked; Quaternion `slerp`: diff `0.5736` / `1.1472` smooth) | 2026-12-17 | Godot 4.8-stable (win64) |
| Lab 3.4 HTML5 Web export (`web/`) | **Exported & live on Vercel** (`gl_compatibility` WebGL2, single-threaded `thread_support=false`, `*.json` packed, `index.wasm` 30.5 MB + `index.pck` 1.14 MB, live at <https://animation-kinematics-and-game-engine.vercel.app>) | 2026-12-17 | Godot 4.8-stable (win64), Vercel |
| Lab 3.5 Clean-clone reproducibility | **Verified** (`git clone` -> `python tests.py` `101 ok` -> `godot_project/` imports & runs `Main.tscn` cleanly with 0 missing-script/asset errors) | 2026-12-17 | Windows 11 Home (Build 26300), Python 3.12.0, Godot 4.8-stable (win64) |

---

## Course Reference Notes & Starter Baseline

### Notes on fixes applied while verifying

- The first draft of `gimbal_lock_demo()` pinned **pitch** at `90 deg` and varied `(yaw, roll)` holding their **sum** constant, on the assumption that gimbal lock always "feels like" the first axis. Running it showed matrix differences of `0.09`-`0.17`, not `~0` -- **not** locked. The actual lock axis depends on the composition order: this engine applies `M = Rz(roll) @ Ry(yaw) @ Rx(pitch)`, so it is the **middle** axis (`yaw`) that locks, and the invariant combination at `yaw=90 deg` is `pitch - roll`, not `pitch + roll`. Fixed and re-verified to `~1e-16`. This is kept in the module as evidence that the derivation, not the intuition, is what should be trusted.
- No other fixes were needed; every other running example matched its hand-derivation on the first run.

### Known deviations from the course plan (starter baseline)

1. **No Godot binary on the authoring host.** `godot_project/` was initially hand-authored as GDScript/text-`.tscn` with procedural meshes so `.tscn` stayed small and free of hand-typed mesh/material sub-resources. **Resolved 2026-09-29:** opened and run in Godot 4.7.2 (and upgraded to 4.8-stable in student labs).
2. **No external rigged asset in starter.** Starter FK/IK arm and walker used Godot primitive meshes (`CapsuleMesh`, `BoxMesh`, `CylinderMesh`) as the documented fallback; **extended in Lab 3.1** with the CC0 rigged `Farmer` `.glb` asset (`FarmerRig`).
3. **Temple case-study artifact in starter.** `temple_blockout.gd` built a procedural stacked-box temple silhouette; **extended in Lab 3.2** by bringing in the student-authored textured **Jam Gadang** model from Module 3 (`[B]` toggles between the two).
4. **Godot project fixes after the first real run (2026-09-29, Godot 4.7.2):**
   - `@tool` + `Engine.is_editor_hint()` guards added so meshes appear in the editor without running animations or saving procedural nodes into `Main.tscn`.
   - `PathCamera` set `current = true` (`[C]` switches to `OverviewCamera`), `PathFollow3D` `rotation_mode = 0`, and `spline_camera.gd` calls `look_at(look_target)`.
   - Temple moved to `(0, 0, 0)` with non-overlapping node positions; `godot_project/data/camera_path.json` added inside `res://data/` (must stay identical to `data/camera_path.json`; exported builds require `*.json` filter).
   - `samples_per_segment` set to `10` (41 samples matching `spline.py`); `Walker` turned into an articulated stick figure with swinging legs and child footfall markers restarting every `loop_seconds = 8.0`.

### Starter Verified Log

| Item | Status | Date | Toolchain |
|---|---|---|---|
| `Module4_EN.tex` compiles | **yes** -- Tectonic 0.17.0, no overfull hbox > 14 pt, 25 pp | 2026-09-06 | Windows 11 |
| `python tests.py` | **ALL CHECKS PASSED (40 ok)** | 2026-09-06 | Python 3.11.9 (stdlib only) |
| `fk.py` / `ik.py` / `spline.py` / `quaternion.py` / `foot_slide_bug.py` | **run green**, transcripts in `Module4_EN.tex` are the actual output | 2026-09-06 | same |
| `../../figures/make_figures_m4.py` | **run green** -- writes `m4_fig1_fk_ik_arm.pdf`, `m4_fig2_gimbal_lock.pdf`, `m4_fig3_spline_path.pdf` | 2026-09-06 | same |
| `godot_project/` | **authored, not editor-verified on this host** (no Godot binary) | 2026-09-06 | Godot 4.2+ (target) |
| `godot_project/` after the item-4 fixes | **runs with no errors or warnings** (headless, 300 frames); confirms `PathCamera` current, 41 curve points, camera faces temple (`dot 1.0000`), footfall gap `0.62 m` at `t = 1.25 s` | 2026-09-29 | Godot 4.7.2 stable (win64) |
