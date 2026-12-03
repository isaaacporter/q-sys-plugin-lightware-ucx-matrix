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

## Current Features

- Metadata Extraction
- Input signal detection
- Source Switching (per output)
- Output Mute