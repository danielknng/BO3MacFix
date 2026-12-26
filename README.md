# BO3MacFix

**This fork adds an app and protections from T7Patch, see [Installing this fork](#installing-this-fork-t7patch-for-mac).
The install guide and FAQ below are for the original BO3MacFix.**

Fixes Black Ops 3 on Mac so custom maps from the Steam Workshop can be played and online matches can be played
with people running the Windows version of the game.

by Emma / InvoxiPlayGames and Anthony / serious.

### Any issues you run into with custom maps or workshop mods should be reported here, and *not* to the mod's author!

## Install Guide: [Installing BO3MacFix](https://github.com/InvoxiPlayGames/BO3MacFix/wiki/Installing-BO3MacFix)

## FAQ: [Frequently Asked Questions](https://github.com/InvoxiPlayGames/BO3MacFix/wiki/Frequently-Asked-Questions-(FAQ))

## Credits

- [Alyssa / alltheamps](https://github.com/shiversoftdev) - guidance, help, t7patch and the cod2map64 patch DLL.
- [The Dobby project](https://github.com/jmpews/Dobby) - code hooking on macOS. (used under the MIT license)

## Installing this fork: T7Patch for Mac

This fork is BO3MacFix with [protections from T7Patch](#protections-from-t7patch) and a small app to start the game.
It is experimental and not an official BO3MacFix release. Report problems with it
[here](https://github.com/danielknng/BO3MacFix/issues), not to BO3MacFix.

You need Black Ops III installed through Steam and, on Apple silicon, Rosetta.

1. Download `T7Patch.zip` from the [latest release](https://github.com/danielknng/BO3MacFix/releases/latest) and open it.
2. Move `T7Patch.app` to Applications and open it. macOS blocks it the first time, because it is not notarised:
   open System Settings, Privacy & Security, click **Open Anyway**, then open it again.
3. Start Steam and sign in.
4. In the app, enter a network password and player name if you want them, and press **Play**.

The first Play downloads the BO3MacFix game files (85 MB) into the game folder. The first game start can take a few
minutes while macOS scans the game.

* **Network password:** everyone in a lobby needs the same one, also Windows players using T7Patch.
* **Player name:** at most 15 characters, empty for your Steam name.
* **Friends only:** limits connections to Steam friends.

The protection is only active when the game is started with **Play**. Starting it from Steam runs it as before.

**Remove:** delete the app and the `BO3MacFix` folder in the game folder, which also holds converted Workshop maps.
If you installed the original BO3MacFix with `Install_BO3MacFix`, run its Uninstall option first, otherwise the game
no longer starts from Steam.

The game files are the unchanged archive of
[BO3MacFix 1.2-beta3](https://github.com/InvoxiPlayGames/BO3MacFix/releases/tag/1.2-beta3) by InvoxiPlayGames and serious.

To build the app yourself, run `make app` with the Xcode command line tools installed.

## What does it do? (Nerd stuff)

### Custom Maps

There are two big issues with Steam Workshop map loading in the current (v98, from 2019) Mac build of BO3:

* Texture (.png) conversion crashes the game when hovering or selecting a workshop map
* Havok navmesh/navvolume files are a different format across PC and Mac

This project hooks into the game to solve both these problems. It solves the texture problem by stubbing out
the faulty function, and solves the navmesh problem by converting it on-the-fly using a modded version of the
modding SDK. We call Wine from within the native Mac game process to call upon the modding SDK, after saving
a snapshot of the Havok navmesh/navvolume data from the map, and the patch to the SDK's cod2map tool takes
that input and outputs in the Mac-encoded format.

A campaign mission with broken navigation meshes is also fixed in the same way.

### Online Play

A macOS update updated the version of libcurl that was included with the OS, which makes online login fail
in Black Ops 3 due to improper usage of the cURL library that's technically "undefined behaviour". This
is fixed here by removing one of the HTTP headers the game manually sets and letting cURL do its thing.

Version numbers are spoofed when signing in to match the Windows version's to enable matchmaking between the
two, along with using updated scripts and assets from the Windows version.

### Protections from T7Patch

Based on [T7Patch](https://github.com/Scroptss/T7Patch-src), which continues [shiversoftdev's t7patch](https://github.com/shiversoftdev/t7patch):

* BO3MacFix itself already drops instant messages which run commands, and with `--friendsonly` those from strangers.
* This fork also drops badly sized instant messages, and Steam P2P packets which run commands or request to join.
  Whether the packet filter stops anything the instant message hook misses is not proven.
* With `--friendsonly`, P2P sessions and info requests are limited to Steam friends.
