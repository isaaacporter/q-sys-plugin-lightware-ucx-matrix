# Q-SYS Plugin: Lightware Taurus UCX Matrix

QSC Q-Sys plugin for [Lightware](https://lightware.com/) Taurus UCX Matrix devices via IP.

## Install

In Q-SYS Designer 10.1 or later: at <https://library.qsys.com>, open
**My Library > My Packages > Add Personal Package**, name it
`Lightware UCX Matrix`, and use this Package URL:

```
https://raw.githubusercontent.com/isaaacporter/q-sys-plugin-lightware-ucx-matrix/main/feed/index.json
```

Then in Designer, open **Tools > Show Asset Installer** and install
`Lightware-UCX-Matrix`.

## Publishing a new version

1. Bump the version and compile the plugin (VS Code build task).
2. Run `package\build_package.ps1 -ReleaseNotes "..."`. It packs the `.qplug`
   into `feed\` and adds the version to `feed\index.json`.
3. Commit and push `feed\`.

## Supported Models

Pick the model in the plugin's **Model** property. The size sets the matrix:

| Model | Device | Video inputs | Video outputs |
|---|---|---|---|
| UCX-2x1 | UCX-2x1-TPX-TX20 | I1 USB-C, I2 HDMI | O1 TPX out |
| DCX-3x1 | DCX-3x1-TPX-TX10 | I1 USB-C, I2-I3 HDMI | O1 TPX out |
| UCX-3x3 | UCX-3x3-TPX-RX20 | I1 TPX in, I2-I3 HDMI | O1-O3 HDMI |
| UCX-4x3 | UCX-4x3-TPX-TX20 | I1-I2 USB-C, I3-I4 HDMI | O1 TPX out, O2-O3 HDMI |

The built-in welcome screen input is not exposed as a route. Control uses LW3
over TCP port 6107, which must stay enabled on the device.

## Current Features

- Metadata Extraction
- Input signal detection
- Source Switching (per output)
- Output Mute