<div align="center">

# 🪟 Windows Rice Configuration

### *A Beautiful & Productive Windows Desktop Environment*

[![Windows](https://img.shields.io/badge/Windows-11-0078D6?style=for-the-badge&logo=windows&logoColor=white)](https://www.microsoft.com/windows)
[![AutoHotkey](https://img.shields.io/badge/AutoHotkey-v2-334455?style=for-the-badge&logo=autohotkey&logoColor=white)](https://www.autohotkey.com/)
[![Komorebi](https://img.shields.io/badge/Komorebi-Tiling%20WM-89b4fa?style=for-the-badge)](https://github.com/LGUG2Z/komorebi)
[![GlazeWM](https://img.shields.io/badge/GlazeWM-tmux%20style-8dbcff?style=for-the-badge)](https://github.com/glzr-io/glazewm)

*Transform your Windows experience with tiling window management, virtual desktop enhancements, and a sleek status bar.*

</div>

---

## 📋 Table of Contents

- [✨ Features](#-features)
- [📦 What's Included](#-whats-included)
- [🚀 Quick Start](#-quick-start)
- [⚙️ Configuration](#️-configuration)
- [⌨️ Keyboard Shortcuts](#️-keyboard-shortcuts)
- [🎨 Customization](#-customization)
- [🤝 Contributing](#-contributing)
- [📄 License](#-license)

---

## ✨ Features

- **🗂️ Tiling Window Management** - Automatic window organization with Komorebi
- **🧩 tmux-style GlazeWM** - `Caps Lock` prefix, separate workspaces per monitor, app switcher, popup terminal, window finder and an auto-hiding workspace bar
- **📊 Custom Status Bar** - Beautiful and functional status bar with YASB
- **🖥️ Enhanced Virtual Desktops** - Advanced virtual desktop management with AutoHotkey
- **⌨️ Keyboard-Driven Workflow** - Comprehensive keyboard shortcuts for maximum productivity
- **🎨 Customizable Aesthetics** - Easily adjustable colors, borders, and themes
- **🔄 Auto-reload Configuration** - Changes apply automatically without restart

---

## 📦 What's Included

The repo holds independent setups. Run only one tiling window manager at a time: **GlazeWM** or **Komorebi**.

### 🧩 GlazeWM (tmux style)

Located in `glazewm/`. Made for GlazeWM 3.10.1 on Windows 10, with one or two monitors.

| File | Purpose |
|------|---------|
| `config.yaml` | GlazeWM config: `Caps Lock` prefix, key bindings, nine workspaces per monitor |
| `bar.ahk` | Small workspace bar with a clock at the top of each monitor. It also handles the number keys and loads the four files below, so they need it running |
| `border.ahk` | Colored border around the active window on Windows 10, where GlazeWM cannot draw its own |
| `popup.ahk` | Popup terminal, like `tmux popup` |
| `find.ahk` | Finds a window by name and jumps to it |
| `mouse.ahk` | With several monitors, makes GlazeWM follow clicks and window drags to another monitor |
| `apps.ahk` | Opens an app, switches to it, or cycles through its windows |
| `cheatsheet.ahk` | Shortcut popup, opened with `Caps Lock` then `?` |

- After the prefix, GlazeWM takes one key and leaves prefix mode, so a mistyped letter or number never reaches the app
- Windows float by default and Windows Terminal tiles; toggle any window with `Caps Lock` then `a`
- The bar stays hidden until you press the prefix or change workspace
- The border turns yellow while GlazeWM waits for a key, and hides while a window moves

### 🪟 Komorebi + YASB Configuration

Located in `komorebi_yasb/`

#### **Komorebi** - Tiling Window Manager
- **File**: `komorebi/komorebi.json`
- Automatic window tiling and stacking
- Custom workspace layouts
- Smart window borders with color indicators
- Application-specific rules
- Multi-monitor support

#### **YASB** - Yet Another Status Bar
- **Files**: `yasb/config.yaml`, `yasb/styles.css`
- Workspace indicators
- Active window display
- Volume control
- Notification center
- Power menu
- Pomodoro timer
- And more widgets!

#### **WHKD** - Windows Hotkey Daemon
- **File**: `komorebi/whkdrc`
- System-wide keyboard shortcuts
- Window management hotkeys

### 🖱️ Virtual Desktop Manager

Located in `multiple-native-desktop/`

#### **VD.ah2** - Virtual Desktop Library
- **File**: `VD.ah2`
- Advanced virtual desktop API
- Cross-version Windows compatibility (Win10/Win11)
- Programmatic desktop switching and window management

#### **VDSwitch.ahk** - Desktop Switcher Script
- **File**: `VDSwitch.ahk`
- Quick desktop switching with Alt+1-7
- Move windows between desktops with Alt+Shift+1-7
- Cycle through desktops with Ctrl+Shift+Win+Arrow
- Pin/unpin windows across desktops
- Launch common applications

---

## 🚀 Quick Start

### Prerequisites

- Windows 10 (version 1809+) or Windows 11
- [GlazeWM](https://github.com/glzr-io/glazewm) - Tiling window manager (for the `glazewm/` setup)
- [Windows Terminal](https://github.com/microsoft/terminal) - Used by the GlazeWM split and popup terminal keys
- [Komorebi](https://github.com/LGUG2Z/komorebi) - Tiling window manager (for the `komorebi_yasb/` setup)
- [YASB](https://github.com/amnweb/yasb) - Status bar
- [AutoHotkey v2](https://www.autohotkey.com/) - For the GlazeWM scripts and virtual desktop enhancements

### GlazeWM Setup

1. **Install GlazeWM and AutoHotkey v2**
   ```powershell
   winget install glzr-io.glazewm
   winget install AutoHotkey.AutoHotkey
   ```

2. **Copy the config** (run from the repo folder; this replaces your current GlazeWM config, so back it up first)
   ```powershell
   New-Item -Path "$env:USERPROFILE\.glzr\glazewm" -ItemType Directory -Force
   Copy-Item -Path ".\glazewm\*" -Destination "$env:USERPROFILE\.glzr\glazewm\" -Force
   ```

3. **Start it**
   ```powershell
   glazewm start
   ```
   To start it at sign-in, right-click the GlazeWM tray icon and choose **Run on startup**.

The config expects AutoHotkey in `C:\Program Files\AutoHotkey\v2`. If yours is elsewhere, change that path in `config.yaml`. Other tools that use `Caps Lock` will conflict with the prefix.

### Komorebi + YASB and Virtual Desktop Setup

1. **Clone the repository**
   ```bash
   git clone https://github.com/nquangit/windows-rice.git
   cd windows-rice
   ```

2. **Install Komorebi**
   ```powershell
   # Using winget
   winget install LGUG2Z.komorebi
   
   # Or using scoop
   scoop install komorebi
   ```

3. **Install YASB**
   ```powershell
   # Using pip
   pip install yasb
   ```

4. **Install AutoHotkey v2**
   ```powershell
   # Using winget
   winget install AutoHotkey.AutoHotkey
   ```

5. **Copy configuration files**

   **For Komorebi + YASB:**
   ```powershell
   # Create config directories if they don't exist
   New-Item -Path "$env:USERPROFILE\.config\komorebi" -ItemType Directory -Force
   New-Item -Path "$env:USERPROFILE\.config\yasb" -ItemType Directory -Force
   
   # Copy Komorebi config
   Copy-Item -Path ".\komorebi_yasb\komorebi\*" -Destination "$env:USERPROFILE\.config\komorebi\" -Recurse -Force
   
   # Copy YASB config
   Copy-Item -Path ".\komorebi_yasb\yasb\*" -Destination "$env:USERPROFILE\.config\yasb\" -Recurse -Force
   ```

   **For Virtual Desktop Manager:**
   - The scripts are ready to use from the `multiple-native-desktop/` folder
   - Simply run `VDSwitch.ahk` to start using enhanced virtual desktop features

6. **Start your new environment**
   ```powershell
   # Start Komorebi
   komorebic start --ahk
   
   # Start YASB
   yasb
   
   # Run Virtual Desktop Manager (optional)
   # Navigate to multiple-native-desktop/ and run VDSwitch.ahk
   ```

---

## ⚙️ Configuration

### GlazeWM Settings

Files live in `~/.glzr/glazewm/`:

- **Prefix key**: replace `caps_lock` in the four places marked `PREFIX KEY` in `config.yaml`
- **Apps**: add a line to `APPS` in `apps.ahk`, then bind a key in the `prefix` mode of `config.yaml`
- **Always tile an app**: add its process under the `set-tiling` rule in `config.yaml`
- **Bar**: edit the values at the top of `bar.ahk` (`ALWAYS_SHOW`, `HIDE_AFTER`, `SHOW_CLOCK`, `CELL`, `FONT`, `TOP`, colors), then restart GlazeWM
- **Border**: edit `BORDER` (thickness, `0` turns it off) and the colors in `border.ahk`, then restart GlazeWM
- **Popup terminal**: edit its size in `popup.ahk`. It opens your default Windows Terminal profile
- **Gaps**: edit `gaps` in `config.yaml` (8px by default)

### Komorebi Settings

Edit `~/.config/komorebi/komorebi.json` to customize:

- **Window Padding**: Adjust `default_workspace_padding` and `default_container_padding`
- **Border Colors**: Modify the `border_colours` section
- **Animation**: Enable/disable window animations
- **Transparency**: Control window transparency effects

### YASB Settings

Edit `~/.config/yasb/config.yaml` to customize:

- **Widgets**: Add/remove widgets in the `widgets` section
- **Bar Position**: Change `alignment.position` (top/bottom)
- **Dimensions**: Adjust bar height and padding
- **Komorebi Integration**: Modify komorebi commands

Edit `~/.config/yasb/styles.css` for visual customization:
- Colors and fonts
- Widget styling
- Animations and transitions

### Virtual Desktop Manager

Edit `multiple-native-desktop/VDSwitch.ahk` to:
- Modify keyboard shortcuts
- Change the number of virtual desktops
- Customize window movement behavior
- Add custom hotkeys for applications

---

## ⌨️ Keyboard Shortcuts

### GlazeWM

Press `Caps Lock`, release it, then press a key. `Shift + Caps Lock` still toggles capitals.

| Key | Action |
|-----|--------|
| `?` | Show all shortcuts |
| `h` `j` `k` `l` | Focus left / down / up / right |
| `Shift + h/j/k/l` | Move window |
| `%` / `"` | Split left-right / top-bottom with a new terminal |
| `` ` `` | Show / hide the popup terminal |
| `/` | Find a window by name |
| `Space` | Switch the workspace between columns and rows |
| `Shift + Space` | Change the split direction for the next window |
| `a` | Toggle tiling / floating |
| `z` / `d` | Fullscreen / minimize |
| `Shift + Q` | Close the window |
| `Shift + R` | Resize with `h` `j` `k` `l`, `Esc` to finish |
| `1`-`9` | Go to a workspace on the current monitor |
| `.` then `1`-`9` | Send window to that workspace |
| `[` / `]` | Previous / next workspace on this monitor |
| `;` / `'` | Focus left / right monitor |
| `<` / `>` | Send window to left / right monitor |
| `Shift + C` / `Shift + E` | Reload config / exit GlazeWM |
| `Esc` | Cancel |

Apps: `v` VS Code, `t` Terminal, `f` Firefox, `m` Teams, `w` WhatsApp, `i` Viber, `s` Excel, `b` Burp Suite, `r` Remote Desktop, `p` KeePassXC, `x` Task Manager, `e` File Explorer.

`Alt + Shift + P` pauses and resumes GlazeWM without the prefix.

### Virtual Desktop Management (VDSwitch.ahk)

| Shortcut | Action |
|----------|--------|
| `Alt + 1-7` | Switch to virtual desktop 1-7 |
| `Alt + Shift + 1-7` | Move active window to desktop 1-7 and follow |
| `Ctrl + Shift + Win + Left/Right` | Cycle through desktops |
| `Win + Alt + Left/Right` | Move window to adjacent desktop and follow |
| `Alt + NumpadAdd` | Create new desktop and switch to it |
| `Win + NumpadAdd` | Create new desktop (without switching) |
| `Ctrl + Shift + NumpadAdd` | Create desktops until there are at least 3 |
| `F1` | Display current desktop number (debug) |
| `F6` | Display desktop number of active window (debug) |

### Application Launchers

| Shortcut | Action |
|----------|--------|
| `Ctrl + Alt + T` | Open Windows Terminal |
| `Alt + E` | Open File Explorer |
| `Alt + I` | Open Settings |
| `Alt + R` | Open Run dialog |
| `Alt + C` | Open Control Center |

### Window Management

| Shortcut | Action |
|----------|--------|
| `Alt + M` | Minimize active window |
| `Alt + N` | Restore active window |
| `Alt + Q` | Close active window |

### System

| Shortcut | Action |
|----------|--------|
| `Ctrl + Alt + R` | Reload AutoHotkey script |
| `Alt + Esc` | Exit script |

### Komorebi Shortcuts

Refer to `komorebi/whkdrc` for the complete list of Komorebi window management shortcuts.

---

## 🎨 Customization

### Themes

The configuration uses a **Catppuccin-inspired** color scheme by default:

- **Focused window border**: `#89b4fa` (Sapphire blue)
- **Stack indicator**: `#00ff99` (Mint green)
- **Monocle mode**: `#f38ba8` (Pink)
- **Unfocused**: `#303030` (Dark gray)

### Modifying Colors

**Komorebi borders** (`komorebi.json`):
```json
"border_colours": {
  "single": "#89b4fa",
  "stack": "#00ff99",
  "floating": "#00ff99",
  "monocle": "#f38ba8",
  "unfocused": "#303030"
}
```

**YASB styling** (`styles.css`):
- Customize widget colors
- Adjust fonts and sizes
- Modify spacing and padding

### Adding Custom Widgets to YASB

Edit `config.yaml` under the `widgets` section to add more functionality:
- System monitors (CPU, RAM, Network)
- Weather information
- Calendar and time
- Media controls
- And more!

Check the [YASB Wiki](https://github.com/amnweb/yasb/wiki) for available widgets.

---

## 🛠️ Troubleshooting

### GlazeWM number keys, layout switch, popup terminal or window finder not working?
- They go through `bar.ahk`. Press `Caps Lock`: if the bar does not appear, exit GlazeWM and start it again
- Check that AutoHotkey v2 is in the path used by `config.yaml`

### Komorebi not starting?
- Ensure you have the latest version installed
- Check logs at `~/.config/komorebi/komorebi.log`
- Try running `komorebic stop` then `komorebic start --ahk`

### YASB not showing?
- Make sure Python and pip are properly installed
- Check if YASB is running in Task Manager
- Verify configuration files are in the correct location

### Virtual Desktop scripts not working?
- Ensure AutoHotkey v2 is installed (not v1)
- Run the script as administrator if needed
- Check Windows version compatibility

---

## 🤝 Contributing

Contributions are welcome! Feel free to:

- Report bugs
- Suggest new features
- Submit pull requests
- Share your configurations

---

## 📄 License

This configuration is provided as-is. Feel free to use and modify as you wish for your own setup.

---

## 🙏 Acknowledgments

- [GlazeWM](https://github.com/glzr-io/glazewm) - Tiling window manager for Windows
- [Komorebi](https://github.com/LGUG2Z/komorebi) - Tiling window manager for Windows
- [YASB](https://github.com/amnweb/yasb) - Status bar application
- [VD.ahk](https://github.com/FuPeiJiang/VD.ahk) - Virtual Desktop library for AutoHotkey (VD.ah2 in this repo)
- The r/unixporn community for inspiration

---

<div align="center">

### ⭐ If you find this useful, please consider giving it a star!

Made with ❤️ for Windows productivity enthusiasts

</div>
