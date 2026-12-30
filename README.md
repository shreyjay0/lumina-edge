# Lumina Edge ✨

<p align="center">
  <img src="Assets/logo-1.png" width="128" height="128" alt="Lumina Edge Logo">
</p>

A beautiful macOS Menu Bar application that adds dynamic, audio-reactive Lumina Edge visualizers to your screen.

<!-- ![Lumina Edge Demo](Assets/demo.gif) -->

## Features

- **Menu Bar App**: Runs quietly in the background. Access settings or quit from the top menu bar.
- **Audio Reactive**: Responds in real-time to system audio using a private Core Audio process tap. No microphone or screen capture is used.
- **Customizable**:
    - Multiple animation patterns (Nebula, Solar Flare, Neon Tracer, etc.)
    - Custom color gradients with presets.
    - Adjustable thickness, blur, and corner radius.
- **Persistent Settings**: Your preferences are saved automatically and persist across restarts.
- **High Performance**: Built with Swift and Metal (via SwiftUI) for minimal CPU impact.

## Installation

1. Download the latest `LuminaEdgeInstaller.dmg`.
2. Open the DMG and drag **LuminaEdge** to your **Applications** folder.
3. Open the app from your Applications folder.
    - *Note: On the first launch, you may need to right-click the app and select "Open" to bypass macOS security warnings for unsigned apps.*

## Usage

- Click the ✨ icon in the Menu Bar to open **Settings**.
- Adjust the visual effects to your liking.
- To quit the app, select **Quit Lumina Edge** from the Menu Bar menu.

## Light shows

Use **Start Session** from the menu bar to launch the selected mode (DJ by default). **End Session** returns to edges. If music is playing but no signal appears, try **Retry Audio Capture** and check the capture status.

To customize the session, open **Settings → Light Show**. Choose the primary display, one listed display or all displays. Set a palette, intensity and sensitivity before pressing **Start show**.

- **DJ** fills the screen with layers of flowing light. Kick strength drives the initial wave. The outer folds follow with a short variable delay. A sustained bass break pulls the ribbons inward, then a strong bass return expands them across the display. The app follows the live mix and cannot predict a future drop.
- **Smart Auto** varies the palette and effect strength with energy and estimated tempo. Beat and drop detection are estimates and work best with clear kicks.
- **Ambient** adds the softer Silk ribbons over your desktop without intercepting clicks. Choose **Return to edges** in Settings to end it.

Shows fade after a second of silence and stop drawing effects after three seconds. If audio never registers, check System Audio Recording Only permission under Privacy & Security → Screen & System Audio Recording and restart the app.

| Key while DJ or Smart Auto has focus | Action |
| --- | --- |
| Esc | Exit to edges |
| B | Toggle blackout |
| Space | Trigger a burst |
| ← / → | Cycle palettes |
| ↑ / ↓ | Adjust intensity |
| − / + (or =) | Adjust live sensitivity in 0.05× steps |
| 0 | Reset sensitivity to 1.00× |
| 1–9 | Recall a saved show in list order |

Move the pointer to the bottom center in DJ or Smart Auto to reveal the live sensitivity slider (0.25×–3.00×). It adjusts the visual response without changing playback volume. Changes stay in the current session settings. Save a new show to keep them across launches.

Saving a show stores its mode, palette, sensitivity and intensity. Clicking a saved name starts it. The show brightness ceiling limits visual opacity independently of saved shows. Flashes are off at launch and limited to one accent per second when enabled. Flashing lights can trigger seizures. Use Reduce Motion to suppress flashes, bursts and rapid movement. The macOS Reduce Motion setting also takes precedence.

### Bluetooth sync and power

If lights hit early, raise **Light delay** in Light show or hover at the bottom of DJ mode. Try 100 ms first, then adjust in 5 ms steps up to 500 ms. Reset to zero when using wired speakers. This setting persists across outputs and modes. It only delays the visuals.

Switching the Mac's default audio output reconnects capture automatically, with up to three attempts. **Save power during quiet passages** is on by default. On battery or in Low Power Mode, edge and DJ animation slow to 24 fps after 1.5 seconds of quiet. Audio analysis continues at full speed.

## Development

### Prerequisites
- macOS 14.2 or later
- Xcode 15.3+ or Command Line Tools with the macOS 14.4 SDK or later

### Building from Source
Run the build script:
```bash
./Scripts/build.sh
```
The built app will be in `build/LuminaEdge.app`.

### Portable Swift checks
Run from the repository root on macOS or Linux with Swift installed.
```bash
swiftc Core/Rhythm.swift Core/PlaybackPolicy.swift Core/AudioWindow.swift Core/LightShow.swift Core/ScenePreset.swift Tests/RhythmTests.swift -o /tmp/lumina-tests && /tmp/lumina-tests
```

### Creating a Distribution DMG
```bash
./Scripts/distribute.sh
```

## License
MIT

