Classic OS 6.0 RC2.1 | iPod Video | Apple title lookup patch

For a 30 GB iPod Video already running the original Classic OS 6 RC2
with a personalized classic-names.bin. This is a test build.
The updater replaces only .rockbox/rockbox.ipod. It keeps your map,
Apple library, audio, bootloader, apps, codecs and settings intact.
The package record rockbox-info.txt stays at RC2 for Mac helper
compatibility. The running firmware identifies itself as RC2.1.
The original RC2 diagnostic verifies the old binary and will therefore
report "RC2 not verified" after this patch.

Before you start
Charge the iPod, keep a separate music backup and confirm you can mount
it in Finder. Stop sync and playback. Do not initialize, erase, restore
or format the player if prompted. If you have no working recovery path,
stop before installing. The Mac needs enough room for a .rockbox backup.

Install
1. Extract the ZIP on your internal Mac drive. Keep its four files together.
2. Connect the player as IPOD. Review the unsigned scripts. Open
   Apply Title Fix.command. Do not disable Mac security.
3. Type APPLY and press Return. The updater checks the old binary,
   creates a verified backup in your home folder and stages the new
   binary before replacing the current one. Wait for RC2.1 verified.
   Keep the backup folder. If any verification fails, stop and read
   the error. Never disconnect during a write.
4. Eject in Finder, disconnect and restart with Menu + Center.
5. Start another song, then select XUHZ again. Check the title in
   Now Playing. Files and Finder continue showing physical filenames.
   If Now Playing still shows XUHZ, skip the rebuild and report that.
6. Only if playback is corrected and the Songs list is stale, use
   Settings > General Settings > Music Library > Export Modifications
   to save ratings and play counts before using Initialize Now once.
   Wait for scanning, restart, finish indexing. Use Import Modifications
   if needed to restore saved ratings. This new scan runs the patched
   code. An earlier scan under RC2 could not fix prefixed paths.

Rollback
From your verified Classic-RC2-Backup folder on the Mac, open Restore
RC2.command and type RESTORE. Wait for confirmation, eject and restart.
This returns the original binary without replacing other files. If the
player cannot boot, restart with Menu + Center and immediately hold
Center + Play/Pause at the Apple logo for Disk Mode. If the volume still
does not mount, stop. Do not use Erase or Restore in Finder.

Validation
The original RC2 core was reproduced byte for byte with GNU Arm 14.2.1,
using the same legacy compatibility flags. The older project toolchain
recommendation is 4.9.4. The inherited memory adjustment warning in
core_alloc.c remains. The new core passed its ipvd checksum. Host tests
used the actual lookup code with a synthetic 181-record index, including
an F40/XUHZ.m4a size fixture. These tests cover lookup, not audio decoding.
The Mac scripts were exercised against a mock player on Linux with
stand-ins for macOS commands. No physical device or Mac run was performed.
The exact prefix on your player is unknown. A distinct nonblank title
tag may still override the Apple title. No library-wide recovery count
is guaranteed.

Build from the classic-os-6.0-rc2-1 branch with an ARM toolchain on PATH.
From a clean source root use the following commands.
    export VERSION=Classic-6.0-RC2.1
    mkdir device && cd device
    ../tools/configure --target=ipodvideo --ram=32 --type=n
    make -j4 bin
The updater is pinned to the distributed binary. A separately built
image will only pass if it is byte-identical.
