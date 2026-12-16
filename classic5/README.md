# Classic OS 6.0 RC2 for iPod Video

This is an experimental Rockbox fork. It requires a working iPod Video
Rockbox bootloader. This package does not change it or Apple's firmware.
Keep the whole current .rockbox folder, including its settings and library.
See Install.txt for Mac installation and rollback.

## Recover Apple titles

Run Mac/Prepare Song Names.command before installing. See Install.txt.
The private Mac copy contains a 512-byte-slot hash table keyed by Apple
path. ClassicNames.pl reads ordinary little-endian iTunesDB track sections
and UTF-16LE or UTF-8 strings. Conflicting duplicate paths are omitted.
The importer supports standard ASCII Apple Music folder paths under
iPod_Control/Music/Fxx and an uncompressed database up to 256 MiB.

During metadata parsing, RC2 checks the full path and any recorded file size.
Real embedded fields take priority except a title equal to the four-character
filename stem or that stem with extension. Missing album artist falls back to
artist. Long strings are shortened on UTF-8 boundaries. The artist pair shares
96 bytes. The title and album have 176 and 128 bytes including terminators.
A missing index or an unmatched path leaves normal metadata handling in place.
A stale map may mismatch a reused path and size. Recreate it after syncing.
No Apple files are edited. The simulator tests use synthetic data.
For an importer smoke test run python3 classic5/test_names.py NEW_DIRECTORY.

## Design
The split home screen uses Adobe Helvetica bitmap fonts, original icons and the open-source PictureFlow renderer. It
does not contain Apple firmware, Apple font binaries or Apple graphics.
The 320 x 240 interface is designed for iPod Video. On Now Playing, the
firmware draws a slanted sleeve and a fading reflection one row at a time.
In Cover Flow, Menu goes from tracks to covers and then to the main menu.

## Controls

* Scroll the wheel to browse. Center selects. Menu backs out.
* Initialize Music first. For Cover Flow, use properly tagged albums
  with cover.jpg in each album folder. Select an album, then a song.
  Hold Menu inside Cover Flow for options including artwork cache updates.
* Extras opens Math Challenge, Letter Mix, Clock, Calendar and more.
  Math Challenge gives ten questions. Select an answer, then continue.
  In Letter Mix, turn the wheel and choose letters for the music clue.
  Left undoes a letter. Retry missed words. First-try solves earn points.
  Menu exits either game.

## Release limitations

Home shows eight rows, with Weather and additional menus below. Music pans
across four preloaded illustrations or four covers prepared on the Mac.
The artwork advances every five seconds when browsing Music on Home.
Wheel input takes priority over Home and Music slide transitions.
Cover Flow uses the existing PictureFlow renderer and indexed album art.
Other screens use native transitions. Settings retains its standard
submenus. Weather reads a dated snapshot from the Mac. The Mac script
has not been tested on macOS. Podcasts, Photos and Videos open folders
and require compatible media. There is no live podcast subscription.
Mac/Daily.command generates English AAC episodes from the supplied ChatGPT transcript only and queues USB transfers. The user must supply the transcript; no private ChatGPT access or external voice subscription is implied.

The iPod Video target always reports 64 MB in its build metadata.
tools/configure and firmware/target/arm/pp/crt0-pp.S implement runtime
memory detection. Real 30 GB hardware remains untested.

## Scope and build

The English interface uses the Classic theme. The existing bootloader,
internal paths, file identifiers, licenses and contributor credits remain.
Other themes, translations and third-party plugins can display other names.
The simulator uses host code. ARM startup, USB and 32 MB operation have not
been validated on hardware. The CI workflow builds with the Rockbox ARM toolchain and uploads the packaged archive. Compilation alone does not establish simulator or physical-device validation.

Source: https://github.com/sinnercell-rgb/iPod-Classic-OS/tree/classic-os-6.0-rc2
With an arm-elf-eabi toolchain on PATH, from the repository root:

    export VERSION=Classic-6.0-RC2
    mkdir build-ipod && cd build-ipod
    ../tools/configure --target=ipodvideo --ram=32 --type=n
    make -j2 && make zip
    cd ..
    python3 classic5/build.py build-ipod/rockbox.zip Classic6.zip

The firmware remains under the GNU GPL. Font notices are in Classic6-fonts.txt.
