# CLAUDE.md: RL Playground (Flutter + native Kotlin, built in the cloud)

This file sets how Claude works on this project. The full product requirements are in
**`info.md`**: build them milestone by milestone (info.md section 14), one working
milestone at a time.

The app: the phone camera scans a tabletop board marked with ArUco markers, turns it into a
4×4 or 5×5 grid, and a **genuine tabular Q-Learning agent** (written in Dart) learns to move
Machine A and Machine B to shorten material travel distance.

## 1. The setup rule: nothing heavy on the laptop

- The laptop has only **Git** and **VS Code**. There is **no Flutter SDK, no Android SDK/Studio,
  no Java/Gradle**. Don't ask the user to install them, and don't run `flutter`, `dart` or `gradle` locally.
- **GitHub Actions builds everything**: `flutter analyze`, `flutter test`, and the Android APK.
  A push to `main` is how code gets compiled and tested.
- The user tests the APK on a real Android phone (downloaded from the run's Artifacts), not an emulator.
  Never claim a feature works until the user has tried it on the phone.
- A 5–10 minute build per change is accepted.
- **Android only**: no Windows, iOS or web builds.

## 2. Repository layout

```
info.md                       product requirements (source of truth)
lib/                          Flutter/Dart app (see section 3)
  logic/                        pure Dart, no widgets: markers, grid mapping, scan voting,
                                later: layout env, reward, Q-learning, storage models
  pages/                        one file per screen
  widgets/                      painters (overlay, grid)
test/                         unit tests for everything in lib/logic
packages/layout_native/       LOCAL FLUTTER PLUGIN with all native Kotlin code
  pubspec.yaml                  (flutter.plugin.platforms.android: package + pluginClass)
  lib/                          Dart API of the plugin (MethodChannel / EventChannel / view type)
  android/build.gradle.kts      CameraX + OpenCV dependencies live HERE
  android/src/main/kotlin/...   camera, ArUco detection, perspective transform
pubspec.yaml                  app; depends on layout_native via `path: packages/layout_native`
.github/workflows/build.yml
.github/scripts/run_and_report.sh
.gitattributes                *.sh text eol=lf
README.md                     plain language: what it does, files table, how to get the app, marker IDs
```

- **The app's own `android/` folder is NOT committed.** CI generates it with
  `flutter create --platforms=android .` and patches it with `sed` (minSdk, app label, lint).
  All native code and native dependencies go in the **local plugin** (`packages/layout_native/`),
  which is committed in full. Its manifest declares the CAMERA permission (merged into the app).
- There are **no AI model files**. OpenCV comes from Maven Central (`org.opencv:opencv:4.12.0`).
  We stay on 4.x: 5.x reorganised modules. ArUco lives in `org.opencv.objdetect` (`ArucoDetector`).
- Don't commit APKs, exports, Q-table dumps or photos unless the user asks.

## 3. Architecture

- **Native Kotlin (in the plugin)**, off the UI thread: CameraX preview + image analysis
  (single background executor, keep-only-latest), OpenCV ArUco detection (`DICT_4X4_50`),
  and the board perspective transform (`Imgproc.getPerspectiveTransform` +
  `Core.perspectiveTransform`) from the 4 corner markers to board coordinates 0..1.
- **Flutter ↔ Kotlin**: MethodChannel `layout_native/methods` (status, pause, resume) and EventChannel
  `layout_native/frames` (per-frame marker corners + board coordinates, normalized 0..1). Numbers only, no images.
- **Camera preview**: an Android `PlatformView` hosting CameraX `PreviewView` (`FIT_CENTER`, `COMPATIBLE`
  mode). PreviewView handles sensor rotation for us. Preview and analysis both use 4:3, and the Flutter box
  uses the analysis frame's aspect ratio, so the `CustomPainter` overlay lines up.
- **Marker IDs** (fixed, also in README): 1 Input, 2 Machine A, 3 Machine B, 4 Storage, 5 Output;
  board corners 10 top-left, 11 top-right, 12 bottom-right, 13 bottom-left (marker centre = board corner);
  obstacles 20–29.
- **Pure-Dart logic** (no Flutter imports), each with tests: marker roles, board→grid mapping, scan voting
  over recent frames; later the layout environment, state encoding, action space, reward function,
  Q-learning agent (sparse Q-table, epsilon-greedy, **seeded Random** for reproducible tests),
  random/greedy baselines, JSON export.
- **RL training runs in a background isolate** (or in small chunks) so the UI never freezes.
- **Storage**: SQLite (sqflite) for layouts, the Q-table, parameters, training history; the Q-table must survive
  closing the app.
- **Screens** (info.md section 10): Home, Camera Scanner, Digital Layout, RL Training, Results, Settings.
- **Honesty rules** (info.md sections 8 and 13): never fabricate detections or training metrics; never claim a
  globally optimal layout ("best found within the training budget"); show state, action, reward and Q-value
  before/after update.
- Portrait only.

## 4. Writing code without a local compiler

Every mistake costs a 10-minute round trip, so check before pushing:

1. **Current Dart package versions**: `curl -s https://pub.dev/api/packages/<name>` gives `latest.version`
   and SDK constraints. Set pubspec `environment:` to match.
2. **Current Android library versions** from Google Maven
   (`https://dl.google.com/android/maven2/<group/as/path>/group-index.xml`) or Maven Central
   (`https://repo1.maven.org/maven2/org/opencv/opencv/maven-metadata.xml`). Don't guess.
3. **Check real APIs before using them**: download the OpenCV sources jar
   (`opencv-<v>-sources.jar` on Maven Central) or Dart package source
   (`https://pub.dev/api/packages/<name>/versions/<v>/archive.tar.gz`) into the scratchpad.
4. Plugin build files follow the Flutter template for the current stable release
   (`flutter/packages/flutter_tools/templates/plugin/android-kotlin.tmpl/build.gradle.kts.tmpl`):
   AGP built-in Kotlin, so no `kotlin-android` plugin id.
5. **Trace every test by hand** against the code before pushing.
6. Prefer explicit code over subtle language rules (e.g. `final x = y!;` and then use `x`).

## 5. The build (GitHub Actions)

Jobs: `test` (pub get → analyze → test) → `android` (generate project → build split APKs).
Every important step runs through `run_and_report.sh`, so a failure's error text is posted as an
**annotation**. Annotations can be read through the public API without signing in; full logs can't.

### Watching a build and reading errors (public repo, no `gh`, no login)

```bash
R=https://api.github.com/repos/<owner>/<repo>
curl -s "$R/actions/runs?per_page=1"                 # id, status, conclusion, head_sha
curl -s "$R/actions/runs/<run_id>/jobs"              # which job/step failed + job ids
curl -s "$R/check-runs/<job_id>/annotations"         # the error text from run_and_report.sh
```
Wait for a run with a background loop (poll every 30 s until `completed`), not foreground sleeps.
If a build fails, read the annotation, fix it, push again, then tell the user what was wrong.
If the repo is private, these calls need a token: ask the user before setting one up.

### Known build gotchas

- **Android lint crashes** in release builds (tool bug): the workflow sets `lint { checkReleaseBuilds = false }`.
- **OpenCV AAR is ~118 MB** (native libs for 4 ABIs). Build with `--split-per-abi`; the user installs the
  **arm64-v8a** APK (almost every modern phone), armeabi-v7a for very old phones.
- OpenCV Java classes are called from JNI: keep them from R8 (`-keep class org.opencv.** { *; }` in the plugin's
  `consumer-rules.pro`).
- **permission_handler_android needs compileSdk 37**; Flutter's default is 36, so the workflow sets the app's
  `compileSdk = 37` with `sed` (fails at `checkReleaseAarMetadata` otherwise).
- **GitHub API limit**: 60 requests/hour without a login. Poll every 60 s at most; if it runs out, read the public
  page `https://github.com/<owner>/<repo>/actions/runs/<id>` instead (annotations are in the HTML).
- CameraX needs minSdk ≥ 23; Flutter's default is 24, the workflow forces at least 24.
- Releases are signed with the debug key (fine for sideloading).

## 6. Git

- Pushing to `main` is how code gets built and tested. Commit and push when a change is ready to try,
  and say so in the reply.
- Add files by path (`git add lib test packages ...`), not `git add .`.

## 7. Talking to the user

- Plain language, no jargon. When explaining options, setup or limits, **use a table**.
- Before each milestone, list what will and won't be possible.
- Say clearly what was run and verified and what wasn't (e.g. "built on GitHub, not tried on a phone yet").
- After a push, report the build result. On success, say exactly where to download the APK.

---

## Project status

| Milestone (info.md section 14) | Status |
|---|---|
| 1. Flutter project, camera, OpenCV, ArUco detection, board calibration | **done**: built on GitHub, confirmed working on the phone 2026-12-14 (see docs/milestone1_report.md) |
| 2. Digital grid, object placement, manual corrections, validation | not started |
| 3. Q-Learning, virtual environment, state/action/reward, unit tests | not started |
| 4. Training screen, live agent view, learning curve, pause/resume | not started |
| 5. Original vs optimized, history, Q-table persistence, JSON export | not started |
| 6. Phone performance testing, speed, policy validation, RL docs | not started |

Update this table as milestones are finished.
