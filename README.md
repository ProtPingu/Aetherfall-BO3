# Aetherfall - Black Ops III

Scripts and tools for Black Ops III on PC (Steam).

| Folder | What it is |
| --- | --- |
| `ZM Menu` | A zombies mod menu: player, weapons, perks, GobbleGums, map, easter eggs, toys and themes |
| `MP Unlock Test` | An experiment: unlocks multiplayer challenges in a private match with bots |
| `Clan Tag Fix` | Gets the clan tag editor working again when your saved tag is `^B^` |

![The zombies menu](ZM%20Menu/preview.png)

## Before you use it

- These change the running game's memory. **You could be banned.** Use them at your own risk.
- The menus are for solo, private and custom games. The zombies menu locks itself in a public match as soon as another real player is there. The MP test only runs in private matches with bots.
- Unlocks save to your real account and there is no undo.
- A game update can move things in memory. The injectors check first, and stop if something is not where it should be.

## What you need

- Windows, and Black Ops III on Steam
- [Python 3](https://www.python.org/downloads/), with "Add to PATH" ticked
- For the two menus: [acts (Atian Tools)](https://github.com/ate47/atian-cod-tools). Put it in a folder called `acts` next to this readme, so that `acts\bin\acts.exe` exists.

## ZM Menu

1. Open the game and go to the zombies lobby.
2. Run `ZM Menu\inject.bat`, then start the map.
3. Press **aim + melee** to open the menu.

Restart the game before you play multiplayer or campaign. They crash with this menu loaded.

Known issue: **Unlock all challenges** sets each counter to its top target, even if yours was already higher.

## MP Unlock Test

1. Set up a private match with only bots.
2. Run `MP Unlock Test\inject.bat` in the lobby, then start the match.
3. Hold **melee + use** to unlock challenges, or **aim + use** to try to clear your clan tag.

It is not known whether the game saves challenges from a private match. The clan tag option did not work when it was tried: use `Clan Tag Fix` instead.

## Clan Tag Fix

`^B...^` means "draw a button icon" in this game. With the tag `^B^`, the editor measures an unfinished icon code, runs past the end of the text, and the game closes.

1. Restart the game with nothing injected and go to the multiplayer lobby.
2. Run `Clan Tag Fix\fix_clantag.bat` and wait until it tells you to open the editor.
3. Leave the window open, type a normal tag in the game's editor and save it.

It only looks for the exact tag `^B^`.

## Credits

- [acts](https://github.com/ate47/atian-cod-tools) by ate47 compiles the scripts.
- The challenge unlock started from a function in another Black Ops III menu.
