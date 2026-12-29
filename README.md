# videre

> videre is latin and means _to see_

It's a supersimple macOS image viewer. The aim is fast startup of app and nothing extra.

# Installation

1. Download the Videre ZIP from the [latest GitHub release](https://github.com/gdandersson/videre/releases/latest).
2. Unzip file
3. Copy "Videre" to Applications
4. Change "Open with.." on the extensions you desire (.jpg, .png, .heic etc) (and click "Change All..")

To open an image from Terminal, use `open -a Videre '/path/to/image.jpg'`.

# Key shortcuts

|Key|Description|
|---|-----------|
|cmd + o|Open an image|
|cmd + shift + o|Open a folder for image navigation|
|cmd + c|Copy image to clipboard|
|i|Show/hide info window|
|f|Enter/exit full screen mode|
|left/right arrow|Cycle between image files (sorted by filename)|
|+|Zoom in|
|-|Zoom out|
|=|Zoom to 100%|
|esc/cmd + q|Quit|

Videre is sandboxed. Opening an individual image grants access to that image only.
Use **File → Open Folder…** to browse the images directly inside a folder with the
arrow keys. Folder access lasts for the current session; Videre does not save
permissions or scan subfolders. An empty or unreadable folder leaves the current
image open. Launching the app without an image shows the Open Image dialog.

# Building and Mac App Store distribution

Run `sh scripts/build-app.sh` to create `.build/Videre.app`. It contains Apple
silicon and Intel binaries and is signed locally with App Sandbox enabled.
This local signature is for testing, not public distribution.

See [Mac App Store preparation](macOS/APP_STORE.md) for signing, packaging,
testing, and the remaining account and store-listing steps.

# Supported fileformats

To get an output of what's supported on your version, run:
> Videre.app/Contents/MacOS/videre --list-fileformats

On macOS 15, it shows:
- avif
- bmp
- gif
- heic
- heif
- jpeg
- jpg
- png
- tif
- tiff
- webp
