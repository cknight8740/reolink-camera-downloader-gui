<div align="center">

# Reolink Camera Bulk Downloader GUI

### Multi-camera recording retrieval. Simplified.

![Platform](https://img.shields.io/badge/Platform-Windows-0078D6?style=for-the-badge&logo=windows)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1-5391FE?style=for-the-badge&logo=powershell)
![Version](https://img.shields.io/badge/Version-3.0.0-blue?style=for-the-badge)
![Status](https://img.shields.io/badge/Status-Active-success?style=for-the-badge)
![Interface](https://img.shields.io/badge/Interface-WinForms-purple?style=for-the-badge)

**A lightweight, portable Windows utility for downloading historical
recordings from multiple Reolink cameras simultaneously.**

[Overview](#overview) •
[Preview](#application-preview) •
[Features](#features) •
[Installation](#installation) •
[Usage](#usage) •
[Architecture](#architecture) •
[Roadmap](#development-roadmap)

</div>

---

## Overview

Retrieving large volumes of historical recordings through Reolink
Client can be a time-consuming and cumbersome process.

**Reolink Camera Bulk Downloader GUI** provides a streamlined
alternative by combining a native Windows graphical interface
with the open-source `reolink-downloader` backend.

Designed with simplicity in mind, the utility allows users to
select multiple cameras, specify a recording date range, and
retrieve existing footage directly from camera SD cards without
manually constructing command-line arguments.

Originally developed to solve a real-world challenge involving
bulk recording retrieval from multiple Reolink RLC-811A cameras.

> [!TIP]
> No separate GUI installation is required. The application
> is distributed as a single portable PowerShell script.

---

## Application Preview

<div align="center">

![Reolink Camera Bulk Downloader GUI](screenshots/application.png)

*The main window with three example cameras, ready to download. Each camera gets its own status, file count and folder shortcut.*

</div>

---

## Features

| Feature | Description |
| :--- | :--- |
| Parallel Downloads | Retrieve recordings from multiple cameras simultaneously. |
| Camera Selection | Select individual cameras or all configured cameras. |
| Date Range Selection | Download a single day, multiple days, or an entire month. |
| Credential Entry | Masked password input without hardcoded credentials. |
| Destination Selection | Choose where downloaded recordings are stored. |
| Automatic Organization | Separate recordings into camera-specific directories. |
| Activity Monitoring | Independent download activity indicators for each camera. |
| File Monitoring | Live local file counts and storage usage. |
| Activity Logging | View downloader output and error messages in real time. |
| Folder Access | Open individual camera folders directly from the interface. |
| Download Cancellation | Stop active download operations when necessary. |
| Source Preservation | Designed to copy recordings without deleting source footage. |
| Portable Deployment | A single PowerShell script with no separate GUI installer. |

---

## Requirements

### System Requirements

| Component | Requirement |
| :--- | :--- |
| Operating System | Microsoft Windows |
| PowerShell | Windows PowerShell 5.1 |
| GUI Framework | Windows Forms |
| Package Manager | `uv` (installed in step 1) |
| Source Download | Git (installed in step 1) |
| Download Backend | `reolink-downloader` |
| Network | Direct connectivity to configured cameras |
| Authentication | Valid camera credentials |
| Storage | Sufficient disk space for requested recordings |

### Camera Compatibility

| Camera Model | Status |
| :--- | :--- |
| Reolink RLC-811A | Confirmed working |
| Other Reolink PoE Cameras | Not independently tested |
| Reolink Wi-Fi Cameras | Not independently tested |
| Reolink NVR Systems | Not independently tested |

Compatibility with additional devices depends on the underlying
downloader and installed camera firmware.

---

## Installation

These steps are for Windows 10 or 11. Do them in order, in the same
Windows account you will use the downloader with.

To open PowerShell, press **Start**, type `powershell` and choose
**Windows PowerShell**. Paste one block at a time and press **Enter**.
Don't choose "Run as administrator"; if Windows asks for permission
during an install, choose **Yes**.

### Step 1 — Install Git and uv

Git is needed because the downloader is installed straight from GitHub.
`uv` installs it, and fetches the right Python by itself.

```powershell
winget install --id Git.Git -e --source winget --accept-source-agreements --accept-package-agreements
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
```

The second line is the installer from
[uv's own guide](https://docs.astral.sh/uv/getting-started/installation/).
If the first says "No available upgrade found", Git was already
installed, which is fine. If `winget` itself is not recognized, install **App Installer**
from the Microsoft Store first.

**Close PowerShell and open a new one**, then check both. Each command
prints a version number:

```powershell
git --version
uv --version
```

### Step 2 — Install the Reolink Downloader

```powershell
uv tool install git+https://github.com/deviantintegral/reolink-downloader
uv tool update-shell
```

The second command puts the downloader where Windows can find it.
**Close PowerShell and open a new one** again, then check:

```powershell
reolink-downloader --help
```

It prints a block of text that starts with `usage: reolink-downloader`.

### Step 3 — Download the GUI

This makes a `ReolinkDownloader` folder in your user folder and saves
the script in it:

```powershell
New-Item -ItemType Directory -Force "$HOME\ReolinkDownloader" | Out-Null
Invoke-WebRequest -UseBasicParsing https://raw.githubusercontent.com/cknight8740/reolink-camera-downloader-gui/main/CameraDownloader.ps1 -OutFile "$HOME\ReolinkDownloader\CameraDownloader.ps1"
```

### Step 4 — Enter Your Cameras' Addresses

You need each camera's IP address. In the Reolink app or client it is
in the camera's settings, under the network information.

Check that this PC can reach a camera, using its address instead of
`192.168.1.101`. The last line has to say `TcpTestSucceeded : True`:

```powershell
Test-NetConnection 192.168.1.101 -Port 9000
```

Open the script in Notepad:

```powershell
notepad "$HOME\ReolinkDownloader\CameraDownloader.ps1"
```

Near the top is this line:

```powershell
$CameraIPs = @('192.168.1.101','192.168.1.102','192.168.1.103')
```

Replace the three example addresses with your own. Keep the quotes, and
put a comma between addresses. With one camera it looks like this:

```powershell
$CameraIPs = @('192.168.1.50')
```

Save with **Ctrl+S** and close Notepad.

### Step 5 — Start It

```powershell
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "$HOME\ReolinkDownloader\CameraDownloader.ps1"
```

A window named **Reolink Camera Bulk Downloader v3** opens with your
cameras listed. Leave PowerShell open while you use it. Next time, only
this step is needed.

> [!NOTE]
> Windows blocks scripts by default. `-ExecutionPolicy Bypass` allows
> this one script for this one run and changes no setting. On a work PC,
> your organization's policy can still block it.

### Optional — Save as MP4

Without `ffmpeg`, recordings are saved as raw `.h264` or `.h265` files,
which VLC plays. To get `.mp4` files, open PowerShell once more, this
time by right-clicking **Windows PowerShell** and choosing **Run as
administrator**, and install it:

```powershell
winget install --id Gyan.FFmpeg -e --source winget --accept-source-agreements --accept-package-agreements
```

Close all PowerShell windows, open a normal one and check that this
prints a version. Then repeat step 5:

```powershell
ffmpeg -version
```

---

## Usage

### Downloading Recordings

1. Launch the application.
2. Select the cameras you want to download recordings from.
3. Select the start date.
4. Select the end date.
5. Enter the camera username and password.
6. Select the destination directory.
7. Click **Download**.
8. Monitor the individual camera activity indicators.
9. Wait for the selected downloads to complete.
10. Open the camera folders to access downloaded recordings.

> [!IMPORTANT]
> Keep the PowerShell application running until all downloads
> have completed. Closing the application may interrupt active
> recording transfers.

### Date Range Examples

| Desired Recordings | Start Date | End Date |
| :--- | :--- | :--- |
| Single Day | 2026-11-01 | 2026-11-01 |
| One Week | 2026-11-01 | 2026-11-07 |
| Entire Month | 2026-11-01 | 2026-11-30 |

The end date is inclusive.

Only recordings still available on the selected cameras can
be retrieved.

### Download Monitoring

Each configured camera has its own:

- Download status.
- Animated activity indicator.
- Local recording file count.
- Local storage usage.
- Destination folder shortcut.
- Camera-specific activity log messages.

This allows users to monitor multiple transfers without waiting
for one camera to finish before starting another.

---

## Recording Organization

Downloaded recordings are automatically separated into
individual directories based on camera IP address.

```text
C:\CameraFTP\
│
├── 192.168.1.101\
│   ├── Recording_001.h265
│   ├── Recording_002.h265
│   └── Recording_003.h265
│
├── 192.168.1.102\
│   ├── Recording_001.h265
│   └── Recording_002.h265
│
└── 192.168.1.103\
    ├── Recording_001.h265
    └── Recording_002.h265
```

The filenames above are illustrative. Actual filenames are
determined by the underlying downloader.

Each camera maintains its own destination folder, preventing
filename collisions between different cameras.

> [!WARNING]
> Overlapping download date ranges may overwrite existing local
> recordings. Duplicate detection and file integrity verification
> are not currently implemented.

---

## Architecture

The application uses a modular architecture that separates
the graphical interface from camera communication and
recording retrieval.

```mermaid
flowchart TD
    GUI["PowerShell Windows Forms GUI"]

    GUI --> PM["Parallel Process Management"]

    PM --> D1["Downloader Instance 1"]
    PM --> D2["Downloader Instance 2"]
    PM --> D3["Downloader Instance 3"]

    D1 <-->|Baichuan Protocol| C1["Reolink Camera 1"]
    D2 <-->|Baichuan Protocol| C2["Reolink Camera 2"]
    D3 <-->|Baichuan Protocol| C3["Reolink Camera 3"]

    D1 --> F1["Camera 1 Folder"]
    D2 --> F2["Camera 2 Folder"]
    D3 --> F3["Camera 3 Folder"]

    F1 --> STORAGE["Local Recording Storage"]
    F2 --> STORAGE
    F3 --> STORAGE

    style GUI fill:#2563eb,color:#fff
    style PM fill:#475569,color:#fff
    style STORAGE fill:#15803d,color:#fff
```

### Application Components

| Component | Responsibility |
| :--- | :--- |
| PowerShell GUI | User interaction, configuration, and visual monitoring. |
| Process Management | Independent downloader execution and monitoring. |
| Reolink Downloader | Camera authentication, recording discovery, and retrieval. |
| Local Storage | Organization and preservation of downloaded recordings. |

Each selected camera operates through an independent downloader
process, allowing simultaneous recording retrieval.

---

## Network Requirements

The download workstation must be able to initiate connections
to the configured Reolink cameras.

Reolink's native Baichuan protocol commonly uses TCP port 9000.

| Protocol | Port | Purpose |
| :--- | :--- | :--- |
| TCP | 9000 | Native Reolink camera communication |

Additional requirements may depend on the camera firmware
and downloader version.

Test native protocol connectivity using PowerShell:

```powershell
Test-NetConnection 192.168.1.101 -Port 9000
```

### Segmented Network Deployment

```mermaid
flowchart LR
    WS["Authorized Download Workstation"]
    FW["Firewall"]
    CAM["Isolated Camera VLAN"]

    WS -->|"Restricted Access"| FW
    FW -->|"Required Camera Ports"| CAM

    style WS fill:#2563eb,color:#fff
    style FW fill:#b45309,color:#fff
    style CAM fill:#15803d,color:#fff
```

For enterprise or segmented environments, configure narrowly
scoped firewall policies permitting communication between
the authorized download workstation and the cameras.

> [!IMPORTANT]
> Internet exposure and external port forwarding are not
> required for local camera recording retrieval.

---

## Tested Environment

The application has been used in the following environment:

| Component | Configuration |
| :--- | :--- |
| Camera Model | Reolink RLC-811A PoE |
| Camera Count | 3 |
| Download Mode | Simultaneous |
| Operating Environment | Microsoft Windows |
| PowerShell Version | 5.1 |
| Network Design | Isolated Camera VLAN |
| Firewall | FortiGate |
| Recording Source | Camera SD Cards |
| Destination | Local Workstation Storage |

Simultaneous historical recording retrieval from all three
cameras was demonstrated successfully.

Broader device compatibility and complete archival integrity
have not been independently validated.

---

## Troubleshooting

| Issue | Recommended Action |
| :--- | :--- |
| Downloader not recognized | Run `uv tool update-shell`, then close PowerShell and open a new one. |
| Invalid credentials | Verify username, password, and case sensitivity. |
| Unable to connect | Verify camera availability and firewall access. |
| "Running scripts is disabled on this system" | Start it with the full command in [step 5](#step-5--start-it), including `-ExecutionPolicy Bypass`. |
| Downloads appear stalled | Review the activity log and destination folder. |
| Recording will not play | Verify file format, transfer completion, and player compatibility. |
| Insufficient disk space | Select a destination with additional available storage. |
| Interrupted transfer | Inspect incomplete files before restarting the download. |

### Authentication

The default Reolink administrator username is typically:

```text
admin
```

Username case sensitivity may affect authentication.

### Recording Playback

Downloaded recordings may use raw H.264 or H.265 video formats,
depending on the camera and downloader configuration.

A compatible media player, such as VLC, may be required.

---

## Current Limitations

The current release is designed for manual, on-demand
recording retrieval.

| Limitation | Current Behavior |
| :--- | :--- |
| Scheduling | Downloads must be manually initiated. |
| Camera Inventory | Camera addresses are configured within the script. |
| Authentication | Selected cameras use shared credentials. |
| Progress Reporting | Activity indicators rather than exact completion percentages. |
| Duplicate Detection | Previously downloaded recordings are not automatically skipped. |
| Integrity Verification | File hash and size verification are not implemented. |
| Interrupted Downloads | Incomplete local files may remain. |
| Credential Handling | The username is passed to the backend as a process argument. The password is too, but only when the backend's own Python isn't found; the activity log says when this happens. |

> [!CAUTION]
> The password is sent to the backend over standard input, so it
> does not appear in process arguments. If the activity log notes
> that the downloader's Python was not found, the password is on the
> command line, where other local programs can read it. Reinstall the
> backend with `uv tool install` to correct this.

---

## Development Roadmap

### Phase 1 — Core Functionality

- [x] Portable PowerShell application
- [x] Windows Forms graphical interface
- [x] Multi-camera selection
- [x] Configurable recording date ranges
- [x] Parallel camera downloads
- [x] Camera-specific output directories
- [x] Individual camera activity monitoring
- [x] Live activity logging
- [x] Download cancellation
- [x] Resizable application interface

### Phase 1.5 — Reliability and Security (on `main`, not in a numbered version yet)

- [x] Password sent over standard input instead of the command line
- [x] **Cancel All** can be retried, and a leftover process no longer blocks closing
- [x] Folder totals counted in the background, so the window doesn't freeze
- [x] Clear message when the destination is empty
- [ ] Confirm these changes with a real camera

### Phase 2 — Download Intelligence

- [ ] Accurate per-camera completion percentages
- [ ] Total recording counts
- [ ] Estimated time remaining
- [ ] Download speed reporting
- [ ] Duplicate recording detection
- [ ] File size and hash verification
- [ ] Temporary download files
- [ ] Safe replacement of incomplete recordings
- [ ] Automatic retry and recovery

### Phase 3 — Configuration Management

- [ ] Dynamic camera inventory
- [ ] User-defined camera names
- [ ] Individual camera credentials
- [ ] Persistent application preferences
- [ ] Windows Credential Manager integration
- [ ] Import and export configuration

### Phase 4 — Automation and Integration

- [ ] Scheduled recording downloads
- [ ] Headless command-line operation
- [ ] Windows Task Scheduler integration
- [ ] Automated recording archival
- [ ] Download manifests
- [ ] MCP server integration
- [ ] AI-assisted recording retrieval

---

## Version History

| Version | Description |
| :--- | :--- |
| Unreleased | Password kept off the command line, more reliable cancel, no freezes on large folders. |
| v3.0.0 | Resizable interface, improved layout, and display scaling. |
| v2.0.0 | Parallel downloads and independent camera monitoring. |
| v1.0.0 | Initial graphical interface and sequential downloading. |

For additional information, see [CHANGELOG.md](CHANGELOG.md).

---

## Contributing

Suggestions, bug reports, and contributions are welcome.

When reporting an issue, please include:

- Camera model.
- Camera firmware version.
- Windows version.
- PowerShell version.
- Downloader version.
- Relevant error messages.
- Steps to reproduce the issue.

> [!WARNING]
> Do not include camera passwords, customer information,
> confidential recordings, or sensitive network details
> in public issue reports.

---

## Acknowledgments

This project provides a graphical interface and process
management layer for the existing open-source
**Reolink Downloader** project.

| Project | Purpose |
| :--- | :--- |
| [reolink-downloader](https://github.com/deviantintegral/reolink-downloader) | Underlying recording retrieval backend |
| [uv](https://github.com/astral-sh/uv) | Python package and environment management |
| Windows Forms | Native Windows graphical interface |
| PowerShell | Application logic and process management |

Credit for the underlying camera communication and recording
retrieval functionality belongs to the original project and
its dependencies.

---

## License

This project is licensed under the GNU General Public License v3.0.
See [LICENSE](LICENSE) for details.

The `reolink-downloader` backend is a separate project distributed
under its own license and is not included in this repository.

---

## Disclaimer

This is an unofficial, independent utility and is not
affiliated with, sponsored by, or endorsed by Reolink.

Use this software only with cameras and recordings that you
are authorized to access.

Always validate downloaded recordings before relying on them
for archival, compliance, or evidence retention purposes.

The application is provided without guarantees of recording
completeness, availability, or compatibility with all devices.

---

<div align="center">

**Built to solve a real-world infrastructure problem.**

*Simple deployment. Parallel downloads. Less manual work.*

![Made with PowerShell](https://img.shields.io/badge/Made%20with-PowerShell-5391FE?style=flat-square&logo=powershell)
![Built for Windows](https://img.shields.io/badge/Built%20for-Windows-0078D6?style=flat-square)
![Development](https://img.shields.io/badge/Development-Ongoing-success?style=flat-square)

</div>
