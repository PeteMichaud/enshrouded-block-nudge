# BlockNudge

Satisfactory-style lock and nudge for block placement in Enshrouded (PC, Steam).

1. Aim a block with the Construction Hammer as usual.
2. Press **H**. The ghost stops following your aim and stays where it is.
3. Tap the arrow keys and Home / End to move it one grid cell (0.5 m) at a time.
4. Left click places it and releases the lock. Press **H** again to release without placing.

That is all it does. It only changes where the cursor is: costs, undo and placement are the
game's own.

Tested on game version 1317040 (Steam build 27093864, the update of 2026-12-01). The game
version is at the top of `enshrouded.log` as `Game Version (SVN)`.

BlockNudge's version number is the game version it is built for: BlockNudge 1317040 works
with game version 1317040. A fix for the same game version gets a suffix (1317040.1). The
game before the 2026-12-01 update (1287369) needs BlockNudge 0.1.0.

## Install

1. Download `BlockNudge-<version>.zip` from the
   [latest release](https://github.com/PeteMichaud/enshrouded-block-nudge/releases/latest).
2. Extract the zip anywhere (right-click > Extract All).
3. With the game closed, double-click `install.cmd`. It finds the game through Steam, copies
   `POWRPROF.dll` and `BlockNudge.ini` next to `enshrouded.exe`, keeps an ini you already
   have, and removes a `dinput8.dll` an older BlockNudge left behind. If Windows warns about
   the script, choose More info > Run anyway.
4. Start the game, then change the two game key bindings listed under [Keys](#keys).

To update, do the same with the new zip. To uninstall, double-click `uninstall.cmd`. The
game is vanilla again; nothing else is touched.

If the game is not found through Steam, run `install.cmd -GameDir "D:\path	o\Enshrouded"`
from a terminal. Or install by hand: open the game folder (in Steam: right-click Enshrouded >
Manage > Browse local files) and copy `POWRPROF.dll` and `BlockNudge.ini` from the zip next to
`enshrouded.exe`. To uninstall by hand, delete those two files.

BlockNudge installs as `POWRPROF.dll`, a DLL the game loads from its own folder at start-up
that no other mod uses, so it runs alongside mods that need `dinput8.dll` (Enshrouded
Building Tools, XHL mods, Creative Mode) and EML's `dbghelp.dll`. Every function of the real
`powrprof.dll` is passed through to the copy in `System32`. Older versions installed as
`dinput8.dll`; that build still exists for mod loaders that chain DLLs (`dist/dinput8.dll`,
renamed to e.g. `BlockNudge.dll`). The ini and the log stay next to `enshrouded.exe`.

## Keys

| Action | Default |
|---|---|
| Lock / unlock the ghost | `H` |
| Nudge forward / back / left / right | arrow keys |
| Nudge up / down | `Home` / `End` |
| Large step (4 cells = 2 m), held while nudging | `Left Shift` |

Forward, back, left and right follow the camera: forward is whichever horizontal grid
direction you are mostly facing. Holding a nudge key repeats. To start over, unlock and lock
again.

Placing a block releases the lock. It is also released by itself when you put the hammer
away.

The keys are the ones Satisfactory uses for its hologram lock and nudge, with the large-step
modifier from its Infinite Nudge mod. The exception is up and down: Satisfactory's
`Page Up` / `Page Down` are Enshrouded's camera zoom.

Two of Enshrouded's own bindings overlap with these, and the mod does not hide key presses
from the game. Change them under Settings > Keyboard & Mouse > Keyboard & Mouse Bindings:

- `H` opens the skills page. Move that to another key.
- The arrow keys are the second binding for walking, so a nudge also moves the character.
  Clear the second binding of the four movement actions.

## Settings

Everything is in `BlockNudge.ini`, with a comment on each setting. Restart the game after a
change. `Enabled=0` turns the mod off completely.

## Compatibility

- The mod finds the game's code by a byte signature, not by address. After a game update
  that changes that code, it installs nothing, writes one line to `BlockNudge.log`, and the
  game runs as vanilla.
- **Enshrouded Building Tools:** its free placement moves the same cursor. Keep free
  placement off while a lock is held. Its defaults also use `Home` (its menu), so rebind one
  of the two mods if you use both.
- **Shroudforge** and other mods with their own hotkeys: rebind in `BlockNudge.ini` if they
  collide.
- **EML (Enshrouded Mod Loader):** works alongside it. EML uses `dbghelp.dll`, a different
  file.
- The keys are read while the game window is in front, including while you type in chat.
- Client only. It is not meant for the dedicated server and does nothing there.

## Troubleshooting

`BlockNudge.log` is written next to `enshrouded.exe` (the previous session is kept as
`BlockNudge.prev.log`). It says whether the game's cursor function was found and hooked, and
logs every lock, unlock and nudge. `Trace=1` in the ini adds a few lines a second with what
the game's cursor is doing, which is what to send with a bug report.

If `H` does nothing, the log says why. The usual reasons are that no block ghost was on
screen, or that a game update changed the code the mod looks for.

## Testing status

How to test a build is in [TESTING.md](TESTING.md). Checked in the game so far:

- [x] The game starts with the DLL present and the log shows the module base and `.text` range.
- [x] The signature matches the installed game version (1317040, Steam build 27093864).
- [x] Locking holds the ghost and the nudge keys move it, with a block in hand.
- [x] Locking does not make the ghost jump (if it does: `SnapOnLock=1`).
- [x] Left and right are the right way round (if not: `FlipLeftRight=1`).
- [x] A click places the block at the locked position and releases the lock.
- [ ] Reach limit when walking away from a locked ghost.
- [ ] Behaviour outside the flame altar area.
- [ ] Right-click removal while locked.
- [ ] Large shapes and prefab pieces.
- [ ] The game's own snapping mode with a locked cursor.
- [ ] `Left Shift` (sprint) and `H` against the game's own bindings.
- [ ] Multiplayer, player-hosted and dedicated server.
- [ ] Loaded alongside Enshrouded Building Tools.

## Building

Windows x64 only. CMake 3.21 or later; MinHook is fetched at a pinned commit.

```
# Unit tests, on any machine
cmake --preset tests && cmake --build --preset tests && ctest --preset tests

# The DLL, cross-compiled with MinGW-w64 (macOS: brew install cmake ninja mingw-w64)
cmake --preset mingw && cmake --build --preset mingw        # build/mingw/dinput8.dll only
cmake --build --preset package                              # a dinput8.dll zip, and refreshes dist/dinput8.dll

# The DLL and tests with Visual Studio 2022 on Windows
cmake --preset msvc && cmake --build --preset msvc          # build/msvc/Release/POWRPROF.dll and dinput8.dll
cmake --build --preset package-msvc                         # the release zip, and refreshes dist/POWRPROF.dll
```

`dist/POWRPROF.dll` (and `dist/dinput8.dll`) are the committed builds of the current source;
rebuild them with the package presets before committing a code change. `POWRPROF.dll` needs
MSVC: its pass-through exports (`src/powrprof_exports.cpp`) are linker directives MinGW lacks. From a checkout on Windows, `install.cmd`
copies it and the ini into the game folder (it finds the game through Steam), and
`install.cmd -Uninstall` removes them. See [TESTING.md](TESTING.md).

The MinGW build links the Universal C Runtime that ships with Windows 10 and 11; the MSVC
build links the C runtime statically. Neither needs anything installed alongside it.

## Credits

The reverse engineering this mod depends on (the cursor function's signature, the layout of
its arguments, and the idea of overriding its result) comes from
[Enshrouded Building Tools](https://github.com/AleksanderWojtal-CC/Enshrouded-BuildingTools)
by Aleksander Wojtal, MIT licence. If you want area fill, replace, blueprints or free
placement, use that mod.

Hooking is done with [MinHook](https://github.com/TsudaKageyu/minhook) by Tsuda Kageyu; see
`THIRD-PARTY-NOTICES.md`.

BlockNudge is MIT licensed; see `LICENSE`.
