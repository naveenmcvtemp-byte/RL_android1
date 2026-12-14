# RL Playground

An Android app that **scans a small tabletop layout with the phone camera** and (in later milestones)
lets a **real Q-Learning agent** learn a better arrangement. Everything runs on the phone: no cloud,
no internet needed after installing.

Full requirements: [info.md](info.md). Working rules for Claude: [CLAUDE.md](CLAUDE.md).

## Status

| Milestone | What it adds | Status |
|---|---|---|
| 1 | Camera, OpenCV, ArUco marker detection, board calibration | **done**, confirmed on a phone ([report](docs/milestone1_report.md)) |
| 2 | Digital grid, manual corrections, layout check | not started |
| 3 | Q-Learning engine (state, actions, reward) + tests | not started |
| 4 | Training screen, live agent view, learning curve | not started |
| 5 | Original vs optimized, history, saved Q-table, JSON export | not started |
| 6 | Phone speed tests, policy checks, RL write-up | not started |

## How to get the app

1. Open the repository on GitHub → **Actions** → the latest green **Build** run.
2. Under **Artifacts**, download **rl-playground-android-apk** (a zip).
3. Unzip it. Copy **`app-arm64-v8a-release.apk`** to the phone and open it
   (almost every phone from the last 8 years). Use `app-armeabi-v7a-release.apk` only on very old phones.
4. Android will ask to allow installing from this source: allow it once.

## Printing the markers

Use the **ArUco 4x4 dictionary (4x4_50)**. A free generator: <https://chev.me/arucogen/>
(set *Dictionary* to **4x4 (50, 100, 250, 1000)**, size about 40–60 mm, print each ID below).

| Marker ID | Meaning | Can the agent move it? |
|---|---|---|
| 1 | Input station | no |
| 2 | Machine A | yes |
| 3 | Machine B | yes |
| 4 | Storage | no |
| 5 | Output station | no |
| 10 | Board corner, top-left | – |
| 11 | Board corner, top-right | – |
| 12 | Board corner, bottom-right | – |
| 13 | Board corner, bottom-left | – |
| 20–29 | Obstacles (optional) | no |

Place the four corner markers so their **centres** sit on the corners of the board area. Keep a white
border around every marker, and lay the board flat and evenly lit.

## Using the scanner (milestone 1)

1. Home → **Scan Layout**, allow the camera.
2. Hold the phone above the board until the cyan outline and grid appear.
3. Each marker gets a coloured box: cyan = corner, green = object, orange = obstacle,
   red = problem (unknown ID, seen twice, or outside the board).
4. Pick **4×4** or **5×5** and press **Scan**. The app combines the last 15 frames and shows
   which cell each object is in and how steady the detection was.

## How it works

| Part | Where | What it does |
|---|---|---|
| Camera | Kotlin, CameraX | live preview + a 1280×960 analysis stream on a background thread |
| Marker detection | Kotlin, OpenCV 4.12 `ArucoDetector` | finds marker IDs and corners in each frame |
| Board calibration | Kotlin, OpenCV `getPerspectiveTransform` | maps every marker onto the flat board (0..1) using the 4 corners |
| Grid mapping and scan voting | Dart (`lib/logic`) | board position → grid cell, majority vote over recent frames |
| Overlay | Flutter `CustomPainter` | boxes, labels, board outline and grid over the preview |

**Why a PlatformView for the preview:** CameraX's `PreviewView` already handles the camera's
rotation on every phone. Showing it as a PlatformView avoids re-implementing that in Flutter.
Preview and analysis both use 4:3 and the whole frame is shown, so the overlay lines up.

## Files

| Path | What it is |
|---|---|
| `lib/main.dart` | app start, portrait lock |
| `lib/pages/` | Home, Scanner, Scan Result screens |
| `lib/logic/` | pure Dart logic: marker IDs, frame parsing, grid mapping, scan voting, FPS, perspective helper |
| `lib/widgets/` | camera overlay and grid drawings |
| `test/` | unit tests for everything in `lib/logic` |
| `packages/layout_native/` | local plugin with all Kotlin code (CameraX + OpenCV) |
| `.github/workflows/build.yml` | cloud build: analyze, test, build the APKs |

The app's `android/` folder is generated during the cloud build and is not stored in the repository.
