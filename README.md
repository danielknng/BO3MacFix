# T7Patch for Mac

An app which starts Call of Duty: Black Ops III on macOS with [BO3MacFix](https://github.com/InvoxiPlayGames/BO3MacFix):
play online with Windows players and load Steam Workshop maps, with a network password, your own player name and a
friends only switch.

Experimental, and not an official BO3MacFix or T7Patch release. Do not report problems with it to BO3MacFix.

## Install

You need Black Ops III installed through Steam and, on Apple silicon, Rosetta.

1. Download `T7Patch.zip` from the [latest release](https://github.com/danielknng/BO3MacFix/releases/latest) and open it.
2. Move `T7Patch.app` to Applications and open it. macOS blocks it the first time, because it is not notarised:
   open System Settings, Privacy & Security, click **Open Anyway**, then open it again.

That is all. The app needs no installer, Terminal or Steam launch options.

## Play

1. Start Steam and sign in.
2. Open T7Patch, fill in what you want and press **Play**.

* **Network password:** everyone in a lobby needs the same one, also Windows players using T7Patch.
* **Player name:** at most 15 characters, empty for your Steam name.
* **Friends only:** limits connections to Steam friends.

The first Play downloads the game files (85 MB) into the game folder. The first game start can take a few minutes while
macOS scans the game.

All of this is only active when the game is started with **Play**. Starting it from Steam runs it as before.

## Remove

Delete the app and the `BO3MacFix` folder in the game folder, which also holds converted Workshop maps. If you ever
installed the original BO3MacFix with `Install_BO3MacFix`, run its Uninstall option first, otherwise the game no longer
starts from Steam.

## What it protects against

* BO3MacFix itself drops instant messages which run commands, and with friends only those from strangers.
* This fork also drops badly sized instant messages, and Steam P2P packets which run commands or request to join.
  Whether the packet filter stops anything the instant message hook misses is not proven.
* With friends only, P2P sessions and info requests are limited to Steam friends.

Most of [T7Patch](https://github.com/Scroptss/T7Patch-src)'s protections are not included, among them the crash fixes
and IP address hiding. Friends only with another player and Workshop maps are untested in this fork.

## Build

Run `make app` with the Xcode command line tools installed. `make test` runs the tests, see
[ARCHITECTURE.md](ARCHITECTURE.md) for the layout.

## How BO3MacFix works

The Mac build of the game (v98, from 2019) crashes on Workshop map textures and uses a different navigation mesh format
than Windows. BO3MacFix stubs out the texture conversion and converts the meshes on the fly with a modded version of the
modding SDK, run through Wine. A campaign mission with broken navigation meshes is fixed the same way.

For online play it removes an HTTP header which breaks login with the current macOS libcurl, reports the Windows version
numbers for matchmaking and uses the Windows scripts and assets.

## Credits and license

* [BO3MacFix](https://github.com/InvoxiPlayGames/BO3MacFix) by Emma / InvoxiPlayGames and Anthony / serious. The game
  files the app downloads are their unchanged 1.2-beta3 archive.
* [Alyssa / alltheamps](https://github.com/shiversoftdev): guidance, help, t7patch and the cod2map64 patch DLL.
* [The Dobby project](https://github.com/jmpews/Dobby): code hooking on macOS (MIT license).

LGPL 2.1, see [LICENSE.txt](LICENSE.txt).
