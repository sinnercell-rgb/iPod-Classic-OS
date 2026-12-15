Classic OS 5.0 Preview 1 • iPod Video
====================================
This package applies Classic5 at first boot. It uses the Classic OS 4.0
Rockbox engine and adds a split home menu, Helvetica fonts, icon panel
and an album-art playback screen. Existing bootloader required.
Home icons use English labels. The original boot logo,
plugins and internal Rockbox screens remain. No new games or Cover Flow.
Keep your complete previous .rockbox on your Mac to restore it later.
Installing as a fresh folder starts with default settings and database.
Do not merge old config.cfg over this build. No bootloader is included.

Source and build
https://github.com/sinnercell-rgb/iPod-Classic-OS/tree/9b8b8f40edf3a4b76bd6d02b73620fa93f9da167
After make zip in build-ipod, from the repository root run
python3 classic5/build.py build-ipod/rockbox.zip Classic5.zip
The Rockbox firmware remains under the GNU GPL. Font notices are in Classic5-fonts.txt.
