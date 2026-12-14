# PROJECT: Flutter Android RL Playground – Camera-Based Layout Optimization

## 1. Project Overview

Build an Android-only Flutter application that demonstrates Reinforcement Learning through a camera-based physical layout optimization experiment.

The application should use the Android phone camera to scan a small physical tabletop layout containing several objects, convert the detected arrangement into a digital 2D grid, and use a Reinforcement Learning agent to discover better object arrangements.

The purpose is educational and experimental: I want to understand how an RL agent observes an environment, chooses actions, receives rewards, learns from previous actions, and eventually discovers better solutions.

This must be a genuine Reinforcement Learning implementation.

The agent must make decisions and learn from rewards. Do not implement a conventional hardcoded optimizer and label it Reinforcement Learning.

## 2. Core Requirements

- Android application only.
- Flutter + Dart frontend.
- Native Kotlin integration where necessary.
- All computer vision runs locally.
- All RL training runs locally.
- No cloud APIs.
- No external inference servers.
- No subscription-based AI services.
- No internet requirement after installation.
- Save training progress and learned Q-values locally.

The application should be usable on a normal Android smartphone.

## 3. Physical Experiment Setup

The application will observe a tabletop containing a small industrial layout.

The physical layout can contain:

- Input station.
- Machine A.
- Machine B.
- Storage area.
- Output station.
- Optional obstacles.

Use printed ArUco markers to identify the objects.

Assign marker IDs:

- ID 1: Input station.
- ID 2: Machine A.
- ID 3: Machine B.
- ID 4: Storage.
- ID 5: Output station.

Use four additional ArUco markers to identify the board corners.

The first version should support a controlled 2D tabletop experiment.

Do not attempt arbitrary warehouse recognition in the first version.

## 4. Camera and Computer Vision

Use:

- Android CameraX for camera capture.
- OpenCV Android SDK for ArUco marker detection.
- OpenCV perspective transformation for board calibration.

Required functionality:

1. Display a live camera preview.
2. Detect the four board corner markers.
3. Detect object markers.
4. Identify each object using its marker ID.
5. Calculate each object's board position.
6. Convert image coordinates into grid coordinates.
7. Draw bounding boxes and labels.
8. Highlight missing or incorrectly detected markers.
9. Provide a manual correction option.
10. Allow the user to confirm the scanned layout.

Do not run image processing on the Flutter UI thread.

Use native Kotlin integration for camera processing and OpenCV where appropriate.

Provide clear camera permission handling.

## 5. Digital Layout Environment

Convert the detected physical layout into a digital grid.

For the first version:

- Use a 4 × 4 or 5 × 5 grid.
- Each cell represents one layout position.
- Fixed stations cannot move.
- Machine A and Machine B are movable.
- No two objects can occupy the same cell.
- Obstacles cannot be occupied.
- The input and output stations remain fixed.

Display the digital layout using Flutter CustomPainter.

Use distinct visual representations for:

- Input station.
- Machine A.
- Machine B.
- Storage.
- Output station.
- Obstacles.
- Empty cells.

The user should be able to correct the layout manually before starting training.

## 6. Reinforcement Learning Engine

Implement genuine Tabular Q-Learning directly in Dart.

Do not use cloud-based RL services.

The RL agent must learn through repeated episodes.

### State representation

Represent the current environment using:

- Position of Machine A.
- Position of Machine B.
- Position of fixed stations.
- Obstacle positions.
- Remaining movement budget.
- Current layout configuration.

Encode the state into a compact deterministic string or integer representation.

Use a sparse Q-table instead of allocating every possible state in advance.

### Action space

Use the following actions:

1. Move Machine A up.
2. Move Machine A down.
3. Move Machine A left.
4. Move Machine A right.
5. Move Machine B up.
6. Move Machine B down.
7. Move Machine B left.
8. Move Machine B right.
9. Finish episode.

Invalid movements must be rejected.

The agent should not move fixed stations or overlap objects.

### Learning parameters

Provide configurable parameters:

- Learning rate alpha.
- Discount factor gamma.
- Exploration rate epsilon.
- Epsilon decay.
- Minimum epsilon.
- Maximum episode count.
- Maximum actions per episode.

Use reasonable defaults:

- Alpha: 0.1.
- Gamma: 0.9.
- Initial epsilon: 1.0.
- Minimum epsilon: 0.05.
- Epsilon decay: 0.995.

Implement epsilon-greedy action selection.

Persist the Q-table and learning parameters between sessions.

### Training environment

Create a virtual environment using the camera-scanned initial layout.

The RL agent should train against this virtual environment.

Do not require the user to physically move the objects after each RL action.

The agent should be able to execute many training episodes quickly inside the phone.

Provide a separate simulation mode to visualize agent actions.

## 7. Reward Function

The primary objective is to reduce material travel distance between the input station, machines, storage, and output station.

Use Manhattan distance for the initial grid-based experiment.

Calculate:

- Total route distance.
- Object-to-object travel distance.
- Congestion penalty.
- Accessibility penalty.
- Collision penalty.
- Movement cost.

Use a reward function based on improvement between the previous and new layout.

Initial reward design:

- Positive reward for reducing route distance.
- Positive reward for reducing congestion.
- Positive reward for completing a valid layout.
- Small movement cost to discourage unnecessary changes.
- Negative reward for invalid movements.
- Negative reward for increased route distance.

Example:

reward =
  2.0 * (previousDistance - newDistance)
  + 5.0 * (previousCongestion - newCongestion)
  - movementCost
  - invalidActionPenalty

Include a terminal reward for achieving a good layout.

Keep reward weights configurable.

Avoid rewarding the agent merely for moving objects. It must improve the overall layout.

## 8. Training Visualization

Create a dedicated RL training screen.

Display:

- Current episode.
- Total episodes.
- Current reward.
- Best reward.
- Current exploration rate.
- Current route distance.
- Number of valid actions.
- Number of invalid actions.
- Training progress.

Display a live grid showing the agent's proposed movements.

Provide controls:

- Start training.
- Pause.
- Resume.
- Stop.
- Reset training.
- Run one episode.
- Watch agent simulation.

Display a learning curve showing reward over episodes.

Do not fabricate training metrics.

## 9. Layout Comparison

After training, display:

### Original layout

The initial arrangement detected by the phone camera.

### Optimized layout

The best valid arrangement discovered by the RL agent.

Compare:

- Original route distance.
- Optimized route distance.
- Distance improvement.
- Congestion.
- Object positions.
- Total movements.

Calculate percentage improvement:

improvement =
  ((originalDistance - optimizedDistance)
   / originalDistance) * 100

Handle zero-distance cases safely.

Allow the user to:

- View original arrangement.
- View proposed arrangement.
- Compare both layouts.
- Reset to original.
- Save optimized layout.
- Apply the recommendation.

Applying the recommendation means displaying target object positions for the user to physically implement. Do not attempt to control physical machinery.

## 10. Application Screens

Create the following screens.

### Screen 1: Home

Title: RL Playground

Show three main options:

- Scan Layout.
- Training History.
- RL Settings.

### Screen 2: Camera Scanner

Show:

- Live camera.
- Detected markers.
- Board boundaries.
- Object names.
- Scan button.
- Camera permission status.

### Screen 3: Digital Layout

Show:

- Detected grid.
- Object positions.
- Fixed and movable objects.
- Manual editing controls.
- Confirm Layout button.

### Screen 4: RL Training

Show:

- Training grid.
- Agent actions.
- Current reward.
- Episode number.
- Learning progress.
- Training controls.

### Screen 5: Results

Show:

- Original layout.
- Best discovered layout.
- Distance comparison.
- Improvement percentage.
- Reward history.
- Save and export controls.

### Screen 6: Settings

Allow configuration of:

- Grid dimensions.
- Learning rate.
- Discount factor.
- Exploration rate.
- Episode count.
- Maximum actions.
- Reward weights.
- Training visualization speed.

## 11. Local Storage

Use SQLite or a suitable local persistence solution.

Save:

- Scanned layouts.
- Original object positions.
- Optimized object positions.
- RL parameters.
- Q-table.
- Training history.
- Episode rewards.
- Training timestamps.

Provide JSON export for the layout and training results.

The application must retain its learned Q-table after being closed and reopened.

## 12. Performance Requirements

All processing must happen on the Android phone.

Use:

- Efficient camera frame processing.
- Background isolates or native processing threads where appropriate.
- Asynchronous local persistence.
- Efficient grid rendering.
- Incremental training updates.

RL training should not freeze the UI.

Start with a small grid and a small number of movable objects.

Do not introduce DQN, neural networks or GPU training in the first version.

Tabular Q-Learning should be sufficient for the initial experiment.

## 13. Important RL Correctness Requirements

This is an educational Reinforcement Learning application.

Make the learning process transparent.

Display:

- Current state.
- Selected action.
- Resulting state.
- Calculated reward.
- Q-value before update.
- Q-value after update.

The agent should explore different valid actions rather than following a predefined sequence.

Use reproducible random seeds for testing.

Provide a baseline comparison against the original layout and a simple random or greedy policy.

Do not claim the RL agent found a globally optimal solution. Report the best layout discovered within the training budget.

## 14. Development Milestones

Build incrementally.

Milestone 1:
- Flutter project.
- Android camera.
- OpenCV integration.
- ArUco detection.
- Board calibration.

Milestone 2:
- Digital grid.
- Object placement.
- Manual corrections.
- Layout validation.

Milestone 3:
- Q-Learning implementation.
- Virtual layout environment.
- State/action/reward engine.
- Unit tests.

Milestone 4:
- Training interface.
- Live agent visualization.
- Learning curve.
- Pause and resume.

Milestone 5:
- Original versus optimized layout.
- Training history.
- Local Q-table persistence.
- JSON export.

Milestone 6:
- Performance testing on an actual Android phone.
- Improve training speed.
- Validate the learned policy.
- Document the RL algorithm.

## 15. Final Deliverable

Deliver a working Android APK and complete Flutter source project.

The application must demonstrate this complete workflow:

1. Open the Android camera.
2. Scan a physical tabletop layout.
3. Detect objects using ArUco markers.
4. Convert the detected layout into a digital grid.
5. Start RL training.
6. Watch the agent move objects virtually.
7. Observe rewards and Q-values changing.
8. Allow the agent to learn through repeated episodes.
9. Display the best layout discovered.
10. Compare the original and proposed arrangements.
11. Save the learned Q-table and export the results.

The final application must demonstrate actual local computer vision and actual reinforcement learning, not a simulated presentation of either technology.

Prioritize a working, verifiable MVP over visual complexity.