# RL Playground: Milestone 1 report

**Status: working.** The user confirmed the app on a real Android phone on 2026-12-14:
camera preview, ArUco marker detection, board calibration and the scan result all work.

| Item | Value |
|---|---|
| Repository | https://github.com/naveenmcvtemp-byte/RL_android1 |
| First green build | Actions run 2 (`49354511552`), commit `d285dee` |
| APK installed | `app-arm64-v8a-release.apk` from the artifact `rl-playground-android-apk` |
| Test sheet | `print/make_marker_sheet.py` → `print/rl_playground_markers.pdf` |

---

## 1. Technology running in the app

### On the phone

| Layer | Technology | Version | What it does here |
|---|---|---|---|
| UI | Flutter (Dart) | Flutter stable 3.50.3 / Dart 3.14.3 at build time | screens, overlay drawing, scan logic |
| Camera permission | `permission_handler` | 13.1.1 | asks for CAMERA, "Open settings" when refused |
| Native bridge | local plugin `packages/layout_native` | – | MethodChannel + EventChannel + PlatformView |
| Camera | Android CameraX (`camera-core`, `camera2`, `lifecycle`, `view`) | 1.6.2 | preview + 1280×960 analysis stream |
| Lifecycle | `androidx.lifecycle:lifecycle-runtime` | 2.8.7 | our own LifecycleOwner, so the camera runs only while the scanner is open |
| Computer vision | OpenCV for Android (`org.opencv:opencv`, Maven Central) | 4.12.0 | `ArucoDetector` (DICT_4X4_50), `getPerspectiveTransform`, `perspectiveTransform` |
| Language (native) | Kotlin, built into AGP (no separate Kotlin plugin) | Kotlin 2.4.20 | plugin code |

### Build (GitHub Actions only, nothing on the laptop)

| Tool | Version / setting |
|---|---|
| Runner | `ubuntu-latest` |
| Java | Temurin 17 (`actions/setup-java@v5`) |
| Flutter | `subosito/flutter-action@v2`, channel stable |
| Android Gradle Plugin / Gradle | 9.3.1 / 9.5.0 (from Flutter's own `flutter create` template) |
| compileSdk | **37** for the app (patched by `sed`), 36 for the plugin |
| minSdk / targetSdk | 24 / 36 |
| Output | `flutter build apk --release --split-per-abi` (arm64-v8a + armeabi-v7a) |
| Checks before the APK | `flutter pub get` (app + plugin), `flutter analyze`, `flutter test` (6 test files) |

---

## 2. Architecture

```
┌──────────────────────── Flutter (Dart, UI thread) ────────────────────────┐
│ HomePage → ScannerPage → ScanResultPage                                    │
│   ScannerPage: AndroidView(PreviewView) + CustomPaint(MarkerOverlayPainter) │
│   lib/logic (pure Dart, unit-tested):                                      │
│     DetectionFrame.fromMap → ScanAggregator (15-frame vote)                │
│     cellForBoardPoint (board 0..1 → grid cell), QuadMapping (grid overlay) │
└───────────▲───────────────────────────────▲───────────────────────────────┘
            │ EventChannel                  │ MethodChannel
            │ "layout_native/frames"        │ "layout_native/methods"
            │ (numbers only, no images)     │ status / pause / resume
┌───────────┴───────────────────────────────┴──── Kotlin plugin ────────────┐
│ LayoutNativePlugin  ── OpenCVLoader.initLocal()                            │
│ CameraPreviewFactory ── PlatformView "layout_native/camera_preview"        │
│ ScannerController (main thread) ── CameraX bind: Preview + ImageAnalysis   │
│   └─ analysis executor (1 background thread, keep-only-latest)            │
│        MarkerDetector: Y plane → Mat → rotate upright → ArucoDetector      │
│        → corner IDs 10–13 → perspective transform → board (u, v)           │
└────────────────────────────────────────────────────────────────────────────┘
```

Per frame, Kotlin sends: frame size, timestamp, processing time, a flat list of
11 numbers per marker (id, centre, 4 corners, normalized 0..1), whether the board was found,
and a flat list of 3 numbers per object (id, u, v on the board).

---

## 3. Why it works: the decisions that mattered

| # | Decision | Problem it avoids |
|---|---|---|
| 1 | **All native code and native dependencies live in a local Flutter plugin**; the app's `android/` folder is generated in CI by `flutter create` | Hand-written or stale `android/` folders that don't match the current Flutter/AGP versions |
| 2 | **Gradle files copied from the Flutter template of the exact stable release** (AGP 9 built-in Kotlin, no `kotlin-android` plugin id, `src/main/kotlin` source dir) | "Plugin already applied"/Kotlin plugin errors with AGP 9 |
| 3 | **Every version looked up** on pub.dev, Google Maven and Maven Central, and **every API checked** in the real source jars (OpenCV 4.12, CameraX 1.6.2, Flutter engine) before writing code | Guessed versions and method names that don't exist |
| 4 | **OpenCV 4.12, not 5.x** | 5.x moved modules around; 4.x has `org.opencv.objdetect.ArucoDetector` |
| 5 | **compileSdk 37** patched in CI | `permission_handler_android` refuses to build against 36 (`checkReleaseAarMetadata`), which was the first build's failure |
| 6 | **`--split-per-abi`** | OpenCV ships ~118 MB of native code for 4 CPU types; one APK per CPU type keeps it small |
| 7 | **R8 keep rule** `-keep class org.opencv.** { *; }` | Release builds strip classes that OpenCV's native code calls through JNI → crash at runtime |
| 8 | **CAMERA permission in the plugin's manifest** (merged into the app) + runtime request with `permission_handler` | Camera silently black when the manifest isn't patched |
| 9 | **CameraX `PreviewView` as a PlatformView** (`COMPATIBLE` = TextureView mode, `FIT_CENTER`) | Wrong rotation or stretched preview, which happens when drawing raw camera textures in Flutter |
| 10 | **Preview and analysis both 4:3**, Flutter box uses the analysis frame's aspect ratio, analysis frame rotated upright with `rotationDegrees` | Overlay boxes not lining up with the markers |
| 11 | **Y plane copied row by row using `rowStride`** | Skewed/garbled images on phones whose rows are padded |
| 12 | **Analysis on its own background thread, keep-only-latest, results posted to the main thread** | Frozen UI; "Methods marked with @UiThread must be executed on the main thread" crashes from EventChannel |
| 13 | **Own LifecycleOwner** + pause/resume when the app goes to the background | Camera left open, or "camera in use" errors after returning to the app |
| 14 | **Pure-Dart logic with unit tests run in CI** | Logic mistakes found by the build, not on the phone |
| 15 | **Every build step runs through `run_and_report.sh`** | Build errors readable without logging in |

---

## 4. Checklist for comparing another app

Use this to find why a different app fails while this one runs.

| Check | This app | Look for in the other app |
|---|---|---|
| Does the build pass at all? | yes, analyze + test + APK | Which step fails, and what is the first error line? |
| Where does native code live? | local plugin, `android/` generated | Hand-edited `android/` folder with old AGP/Gradle/Kotlin versions? |
| AGP / Kotlin setup | AGP 9.3.1 built-in Kotlin | `id("kotlin-android")` or `org.jetbrains.kotlin.android` applied with AGP 9? |
| compileSdk | 37 | 36 or lower while a dependency needs 37? |
| minSdk | 24 | Below what a library needs? (e.g. MediaPipe Tasks Vision needs 28) |
| Native libraries | OpenCV from Maven, kept by R8 | Missing `-keep`/`-dontwarn` rules (MediaPipe, LiteRT)? Model files missing or compressed (`noCompress "task"`)? |
| Permissions | CAMERA in plugin manifest + runtime request | Permission declared? Requested at runtime? |
| Camera preview | PreviewView PlatformView | Black preview, wrong rotation or misaligned overlay? |
| Threading | background executor, main-thread channel sends | Heavy work on the UI thread, or channel calls from a background thread? |
| Does it crash on start? | no | Crash right after opening: often a missing native library, missing model file, or an R8-stripped class |

---

## 5. Comparison: why Pose_capture crashes on start (checked 2026-12-15)

Source: the crash log that Pose_capture's own CI emulator test posted (build 4).

```
FATAL EXCEPTION: pool-2-thread-1
java.lang.ExceptionInInitializerError
  at com.google.mediapipe.tasks.core.TaskRunner.create
  at com.google.mediapipe.tasks.vision.poselandmarker.PoseLandmarker.createFromOptions
Caused by: java.lang.IllegalStateException: no caller found on the stack for: ct
  at com.google.mediapipe.framework.Graph.<clinit>
```

| Step | What happens |
|---|---|
| 1 | The release build runs R8, which renames classes to short names (`ct`, `x2`) to make the APK smaller |
| 2 | MediaPipe logs through **Flogger**, which works out who called it by reading **class names on the call stack** |
| 3 | The names are renamed, so Flogger can't find its caller and throws while MediaPipe's `Graph` class loads |
| 4 | This happens on a background thread with nothing catching it, so Android kills the whole app |

**Why RL Playground doesn't hit this:**
- OpenCV doesn't look up class names at runtime. Its only need is that JNI-called classes keep their names, and `-keep class org.opencv.**` covers that.
- RL Playground has no model files, no protobuf and no GPU delegate.
- Its frame analysis catches every error (`catch (t: Throwable)`) and sends it to the screen instead of crashing.

**Fix already in Pose_capture** (commit `a625170`): `-keep class com.google.common.flogger.** { *; }` and catching
model-loading errors. Its build 5 was still running when this was written, and it still needs a phone test.
