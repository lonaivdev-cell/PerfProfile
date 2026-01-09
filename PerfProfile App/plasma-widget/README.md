# PerfProfiles Plasma Widget

A native KDE Plasma 6 widget for switching performance profiles and monitoring CPU/GPU temperatures.

## Features

- **5 Performance Profiles**: Chill, Night, Normal, High, OC
- **Real-time monitoring**: CPU & GPU temperatures and usage
- **Max temperature tracking**: Records peak temps since last reset/restart
- **Two view modes**: Compact and Detailed (toggle with button)
- **Native theming**: Follows your Plasma color scheme automatically
- **Reset button**: Clear max temperature records

## Requirements

- KDE Plasma 6.0+
- The perfprofiles shell scripts installed at `~/.config/eww/perfprofiles/scripts/`
- `sensors` (lm_sensors) with zenpower for CPU temp
- `nvidia-smi` for GPU monitoring

## Installation

```bash
chmod +x install.sh
./install.sh
```

Then add the widget:
1. Right-click desktop → "Enter Edit Mode"
2. Click "Add Widgets"
3. Search "PerfProfiles"
4. Drag to desktop

## Views

**Compact View (default):**
```
┌──────────────────────────────┐
│ [❄] [🌙] [😊] [🏃] [🔥]     │
│──────────────────────────────│
│ CPU    42°C       max 67°C   │
│ GPU    45°C       max 71°C   │
│ [≡]                    [↻]   │
└──────────────────────────────┘
```

**Detailed View:**
```
┌──────────────────────────────┐
│ [❄] [🌙] [😊] [🏃] [🔥]     │
│──────────────────────────────│
│ CPU   2%   42°C    max 67°C  │
│ GPU  13%   45°C    max 71°C  │
│        ── Normal ──          │
│ [≡]                    [↻]   │
└──────────────────────────────┘
```

## Troubleshooting

**Widget not appearing in list:**
```bash
# Restart plasmashell
plasmashell --replace &
```

**Temperatures showing 0:**
- Check that `sensors zenpower-pci-00c3` works in terminal
- Check that `nvidia-smi` works in terminal

**Buttons not working:**
- Ensure scripts exist at `~/.config/eww/perfprofiles/scripts/`
- Ensure scripts are executable: `chmod +x ~/.config/eww/perfprofiles/scripts/*.sh`
- Check sudoers is configured for passwordless cpupower/nvidia-smi

## Uninstall

```bash
rm -rf ~/.local/share/plasma/plasmoids/org.kde.plasma.perfprofiles
plasmashell --replace &
```
