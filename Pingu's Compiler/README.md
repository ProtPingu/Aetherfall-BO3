# Pingu's Compiler

Compiles Black Ops III GSC menus and loads them into the game. Works with the 2026 game updates.

## Use

**First time only:** run `Get engine files.cmd`. It gets six files that this program needs from their author's own release
and checks them. Skip it if `bin` already has `TreyarchCompiler.dll`.

1. Open `Pingu's Compiler.exe`.
2. Click **Add folder...** and choose a menu's folder, or drag the folder into the window. It stays in your list, so
   you only do this once. For a menu that is already compiled (one `.gsc` or `.gscc` file), use **Add compiled file...**
3. Open the game and go to the lobby of the mode the menu is for: zombies or multiplayer.
4. Choose a menu in the list and click **Inject**, then start the map.
   "Menu injected" shows on top of the game for a few seconds. (Not if the game runs in exclusive fullscreen; use
   windowed or fullscreen windowed.)
5. Back in the lobby and finished? Click **Restore original**.

**Build only** compiles a menu without touching the game, which is a quick way to check for mistakes.
The list is kept in `saved menus.txt` in this folder.

Use menus in solo or private matches. Modded scripts in public matches can get an account banned.

## Zombies and multiplayer

Both work the same way. You are asked before injecting a menu into the wrong mode, which would probably crash the game.
A menu's mode comes from the scripts it uses (`scripts/zm/...` or `scripts/mp/...`), or else from `symbols=zm` or
`symbols=mp` in its `gsc.conf`. Use multiplayer menus in private and custom matches, with friends or bots.

## Menu projects

T7 Compiler projects work unchanged, including `gsc.conf` (`symbols`, `script`, `scriptlocation`, `file`, `game`).
Mod tools spelling also works: `&func`, `#using`, `#define NAME value`, `private`.

## Safety checks

- **Program files:** before each build, the files in `bin` are compared with their known checksums. If one was changed or
  is damaged, or a strange program file was added, nothing runs.
- **Downloaded menus:** a menu's `gsc.conf` cannot read scripts from, or save files to, anywhere outside the menu's folder.
- **Changed files:** every build writes `compiled.gscc.sha256` next to the menu. You are asked before injecting a compiled
  file that is different from when it was compiled or added to your list.
- **Your account:** you are asked before injecting a menu that uses a known function for changing saved stats or rewards.
- **Double injecting:** you are asked before replacing a script that another program already put in the game.

These catch damage, mix-ups and careless menus. They cannot prove that a menu is safe, and they do not help against
someone who can replace the whole program. They do not hide anything from anti-cheat.

## Command line and VS Code

```
bin\pingu.exe new "C:\path\My Menu"      make a starter project with VS Code tasks
bin\pingu.exe new "C:\path\My Menu" --mp  the same for multiplayer; it stays off in public matches
bin\pingu.exe build "C:\path\My Menu"    compile to compiled.gscc
bin\pingu.exe check "C:\path\My Menu"    look for the game and the script to replace; changes nothing
bin\pingu.exe inject "C:\path\My Menu"   compile and load into the running game
bin\pingu.exe verify "compiled.gscc"     check a compiled menu against the .sha256 file next to it
```

In VS Code, open the project folder and press Ctrl+Shift+B to build. Errors link to the exact line.
To switch an existing project over, point the command in its `.vscode\tasks.json` at `bin\pingu.exe`.

## Limits

- Black Ops III on Steam only.
- Scripts with detours compile, to a `.gsic` file, but cannot be injected. They need T7 Compiler's in-game runtime,
  which was made for the old game version.
- No hot loading, `#insert`, `#using_animtree` or macros with arguments.

## After a game update

The program first looks for the game's script list where the 2026 version keeps it, then searches the game's memory.

## Parts

- `src` is the source code. `src\rebuild.cmd` rebuilds both programs with the C# compiler that comes with Windows.
- `tests\run.cmd` runs the tests, using a stand-in process instead of the game.
- The language engine is from T7 Compiler, by Serious (github.com/shiversoftdev/t7-compiler). That project shows no
  licence, so its files are not shared here. `Get engine files.cmd` gets them from there.
