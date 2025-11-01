# macOS Clock Overlay

> A beautiful, customizable transparent clock display for macOS that stays visible in the bottom-right corner of your screen.

[![Platform](https://img.shields.io/badge/platform-macOS-lightgrey.svg)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-5.0+-orange.svg)](https://swift.org/)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

## ✨ Features

- ⏰ **Always Visible** - Clock displays in the bottom-right corner, visible across all spaces and desktops
- 🎨 **Fully Customizable** - Adjust transparency, font family, font size, and text color to match your style
- 👆 **Click-Through** - Window is completely transparent to mouse clicks, so you can interact with applications normally
- ✨ **Hover Fade Effect** - Automatically fades when you hover over it, making it easier to see what's behind
- 📍 **Multi-Monitor Support** - Choose which display to show the clock on
- 💾 **Persistent Settings** - All preferences are saved and restored on app restart
- 🎯 **Minimal UI** - Clean menu bar icon for easy access to settings

## 📸 Screenshots

_Add screenshots of your clock overlay here!_

## 🚀 Quick Start

### Prerequisites

- macOS 10.14 (Mojave) or later
- Xcode Command Line Tools (for building)
- Accessibility permissions (granted on first run for mouse tracking)

### Installation

#### Option 1: Build from Source

1. Clone this repository:
   ```bash
   git clone https://github.com/yourusername/ir-mac-clock.git
   cd ir-mac-clock
   ```

2. Build the app:
   ```bash
   ./build.sh
   ```

3. Run the app:
   ```bash
   open ClockOverlay.app
   ```
   
   Or drag `ClockOverlay.app` to your Applications folder.

#### Option 2: Simple Executable Build

If you just want a simple executable:

```bash
swiftc -o ClockOverlay main.swift -framework AppKit
./ClockOverlay
```

### Building with Make

You can also use the included Makefile:

```bash
# Build executable
make build

# Build app bundle
make app

# Build and run
make run

# Clean build artifacts
make clean
```

## 📖 Usage

### First Launch

1. Launch the app (it will appear in your menu bar)
2. macOS may prompt you for **Accessibility permissions** - grant them for the hover effect to work
3. The clock will appear in the bottom-right corner of your screen

### Accessing Settings

Click the clock icon in the menu bar (top-right of your screen) to access:

- **Transparency** - Set opacity from 10% to 100%
- **Font Size** - Choose from 12pt to 64pt
- **Font** - Select from available system fonts (Helvetica Neue, Arial, Times New Roman, etc.)
- **Color...** - Opens macOS color picker to customize text color
- **Display On** - Choose which monitor to display the clock on (multi-monitor setups)
- **Quit Clock Overlay** - Exit the application

### Customization Tips

- **Low Transparency**: Set transparency to 10-30% for a subtle, unobtrusive display
- **High Contrast**: Use bold fonts with contrasting colors for better visibility
- **Hover Effect**: The clock automatically fades to 30% of its set transparency when you hover over it
- **Position**: Clock is positioned 30px from the right and bottom edges

## 🛠️ How It Works

The app creates a borderless, transparent window that:

- Uses `NSWindow.Level.floating` to stay on top of other windows
- Sets `canJoinAllSpaces` to appear on all macOS Spaces/Desktops
- Implements click-through using `ignoresMouseEvents`
- Uses global mouse tracking for the hover fade effect
- Persists settings using `UserDefaults`

## 📋 Requirements

- **macOS**: 10.14 (Mojave) or later
- **Swift**: 5.0 or later (comes with Xcode)
- **Permissions**: Accessibility (for mouse tracking - will be prompted on first run)

## 🔧 Troubleshooting

### Hover Effect Not Working

- Go to **System Preferences** → **Security & Privacy** → **Privacy** → **Accessibility**
- Make sure Clock Overlay is checked/enabled
- If it's already enabled, uncheck and re-check it, then restart the app

### Clock Not Visible

- Check that transparency isn't set too low (try increasing it)
- Try changing the text color to something more visible
- Verify the app is running by checking the menu bar for the clock icon
- Try restarting the app

### Clock Not Staying On Top

- Make sure you're running the latest version
- The window uses `NSWindow.Level.floating` which should keep it above most windows
- Some full-screen applications may overlay it (this is expected macOS behavior)

### Build Errors

- Make sure Xcode Command Line Tools are installed:
  ```bash
  xcode-select --install
  ```
- Ensure you're using Swift 5.0 or later:
  ```bash
  swift --version
  ```

## 🏗️ Project Structure

```
ir-mac-clock/
├── main.swift              # Main application code
├── build.sh                # Build script for creating app bundle
├── Makefile               # Makefile with common tasks
├── create_app_icon.swift  # Script to generate app icon
├── AppIcon.png            # Application icon
└── README.md              # This file
```

## 🤝 Contributing

Contributions are welcome! Feel free to:

- Report bugs
- Suggest new features
- Submit pull requests
- Improve documentation

## 📝 License

[Add your license here - MIT, GPL, etc.]

## 🙏 Acknowledgments

Built with Swift and AppKit for macOS.

---

**Enjoy your always-visible clock!** ⏰
