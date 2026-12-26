# Changelog

All notable changes to this project are documented in this file.

## [Unreleased]

- README: installation steps rewritten to be followed literally. Adds Git, the PATH step, commands that download and open the script, and a start command that works with Windows' default script policy.
- The camera password is no longer passed on the downloader's command line, where other programs on the PC could read it. The script starts the downloader through its own Python and sends the password over standard input. If that Python isn't found, the old method is used and the activity log says so.
- **Cancel All** can be pressed again if a download doesn't stop, and a leftover process no longer keeps the window from closing.
- Folder totals are counted in the background, so large folders and slow network drives don't freeze the window.
- An empty destination shows a message instead of an error.

## [3.0.0]

- Resizable interface, improved layout, and display scaling.

## [2.0.0]

- Parallel downloads and independent camera monitoring.

## [1.0.0]

- Initial graphical interface and sequential downloading.
