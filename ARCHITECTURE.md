# Architecture

BO3MacFix is a library loaded into the Mac build of Black Ops III, which hooks the game's functions. This fork adds
protections from T7Patch and an app which starts the game with the library.

## Folders

- `source/`: the library. `bo3macfix.c` installs the hooks and is where to start reading. `t7patch.c` decides which
  packets and messages are dropped and has no game or Steam dependencies. `steam.c` wraps the Steam API.
- `tests/`: tests for `t7patch.c` and `steam.c`, run with `make test`.
- `app/`: the launcher app, one file.
- `installer/`, `launcher/`: the original BO3MacFix way to load the library on every start from Steam.
- `c2mpatch/`, `scripts/`, `lib/`: the map tool patch, game scripts and Dobby.

## Data flow

The app finds the game through Steam's library list, checks the executable's hash, downloads the game files once,
copies the library into the game folder and starts the game executable with `DYLD_INSERT_LIBRARIES`. Settings reach the
library as `BO3MACFIX_*` environment variables. Inside the game, received packets pass through the hooked Steam
networking interface into `t7_check_packet`.

## Decisions

- The app starts the game itself and leaves its files unchanged, so removing it needs no uninstaller.
- The game files are not part of the repository. The app downloads them from a release and checks their SHA-256.
- Game addresses are only valid for one executable, so the app refuses any other.
- T7Patch has no license file: its behaviour was rewritten here, no code was copied.
