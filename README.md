# Lumina Edge ✨

<p align="center">
  <img src="Assets/logo-1.png" width="128" height="128" alt="Lumina Edge Logo">
</p>

A beautiful macOS Menu Bar application that adds dynamic, audio-reactive Lumina Edge visualizers to your screen.

<!-- ![Lumina Edge Demo](Assets/demo.gif) -->

## Features

- **Menu Bar App**: Runs quietly in the background. Access settings or quit from the top menu bar.
- **Audio Reactive**: Responds in real-time to system audio using `ScreenCaptureKit`.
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

## Development

### Prerequisites
- macOS 13.0 or later
- Swift 5.7+

### Building from Source
Run the build script:
```bash
./Scripts/build.sh
```
The built app will be in `build/LuminaEdge.app`.

### Creating a Distribution DMG
```bash
./Scripts/distribute.sh
```

## License
MIT

