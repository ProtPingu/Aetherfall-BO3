# Aetherfall - Black Ops III

Scripts and tools for Black Ops III on PC (Steam).

| Folder | What it is |
| --- | --- |
| `Pingu's Compiler` | My own compiler and injector, built around T7 Compiler's language engine: choose a menu and click **Inject** |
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

- Windows 10 or 11, and Black Ops III on Steam
- `Pingu's Compiler`, which is in this repo. It builds the menus and puts them in the game.
- Only for `Clan Tag Fix`: [Python 3](https://www.python.org/downloads/), with "Add to PATH" ticked

## Setting up (once)

1. On this page, click **Code**, then **Download ZIP**, and unzip it.
2. Run `Pingu's Compiler\Get engine files.cmd`. It gets six files the compiler needs from their author's own release and checks each one.
3. Open `Pingu's Compiler\Pingu's Compiler.exe`.
4. Click **Add folder...** and choose the `ZM Menu` folder. It stays in your list, so you only do this once. Do the same for `MP Unlock Test` if you want it.

## Pingu's Compiler

- Keeps a list of your menus, so you don't have to look for them again
- **Inject** builds the chosen menu and loads it into the game. **Build only** checks it for mistakes, and shows the file and line.
- **Restore original** takes the menu out again. Do this in the lobby.
- Works with zombies and multiplayer menus, and asks before you inject one into the wrong mode
- Shows a message on top of the game when the menu is in
- Asks first if a menu can change your account, if a compiled file was changed, or if another script is already in the game
- Checks its own files before every build
- Works with T7 Compiler projects, and from VS Code or the command line

More in [its own readme](Pingu's%20Compiler/README.md).

## ZM Menu

1. Open the game and go to the zombies lobby.
2. In Pingu's Compiler, choose `ZM Menu` and click **Inject**, then start the map.
3. Press **aim + melee** to open the menu.

Restart the game before you play multiplayer or campaign. They crash with this menu loaded.

Three options change your real account: **Liquid Divinium**, **Unlock all challenges** and **Clear clan tag**. No other option is meant to, but the game can still save normal stats such as kills and rounds.

**Unlock all challenges** only raises counters: one that is already higher stays as it is. Weapon challenges are added to every time you use it, so use it once.

See [every ZM Menu option](#every-zm-menu-option) below.

## MP Unlock Test

1. Set up a private match with only bots.
2. In the lobby, choose `MP Unlock Test` in Pingu's Compiler and click **Inject**, then start the match.
3. Use these in the match:

- **Hold melee + use**: unlock all multiplayer challenges, including weapon and attachment ones. It works once per match and shows a progress bar. **Changes your real account**
- **Hold aim + use**: try to clear your clan tag. **Changes your real account**
- **When you spawn**: shows how many challenges are done, whether the game says this match saves stats, and whether your clan tag is set

It never touches career stats, rank or prestige, and it stops if another player joins.

It is not known whether the game saves challenges from a private match. The clan tag option did not work when it was tried: use `Clan Tag Fix` instead.

## Clan Tag Fix

`^B...^` means "draw a button icon" in this game. With the tag `^B^`, the editor measures an unfinished icon code, runs past the end of the text, and the game closes.

1. Restart the game with nothing injected and go to the multiplayer lobby.
2. Run `Clan Tag Fix\fix_clantag.bat` and wait until it tells you to open the editor.
3. Leave the window open, type a normal tag in the game's editor and save it.

It only looks for the exact tag `^B^`.

## Every ZM Menu option

Grouped by menu page. *(page)* opens another page.

**Quick start**

- **Easy game**: God mode, ammo, perks and points
- **Ready for round 20**: Perks, points, upgraded gun, round 20
- **Chaos**: Explosions, low gravity, power-up rain
- **Nightmare**: Endless horde at full speed
- **Superhero**: Punch, slam, speed and big health
- **Photo mode**: No display, frozen zombies, free flying
- **Turn everything off**: Back to a normal game

**My player**

- **God mode**: Nothing can hurt you, even falling out
- **Infinite ammo**: Never reload
- **Zombies ignore**: Zombies walk straight past
- **Liquid Divinium**: 200 every second. **Changes your real account**
- **Unlock all challenges**: Permanent. Asks "Are you sure?" first. **Changes your real account**
- **Health**: Max health, healing, reviving *(page)*
- **Movement**: Speed, jumping, flying, teleport *(page)*
- **Extras**: Aim, special weapon, third person *(page)*
- **Bonus skills**: Quiet extras the perk machines lack *(page)*
- **Perks**: Give or remove any perk *(page)*
- **Points**: Give, take or earn faster *(page)*

**Health**

- **Full health**
- **Max health**: Select to change
- **Heal on kills**: Every kill gives back some health
- **Fast healing**: Health comes straight back
- **Revive**
- **Auto-revive**: Co-op: get straight back up
- **Knock down**: Puts them in last stand. Other players only

**Movement**

- **Run speed**: Select to change
- **Endless sprint**: Never run out of breath
- **Super jump**: Jump much higher
- **Air jump**: Jump once more in the air
- **Jetpack**: Hold jump to fly
- **No clip**: Hold sprint to fly through walls
- **Launch into the air**: Straight up
- **Teleport**: Save a spot, or jump to a place *(page)*
- **Freeze**: Can't move or look around. Other players only

**Teleport**

- **Save position**
- **Load position**
- **To crosshair**
- **Places**: Mystery box, perks, Pack-a-Punch *(page)*
- **Bring to me**: Other players only
- **Go to player**: Other players only
- **Swap places**: You go there, they come here. Other players only

**Places**

- The places on this map, such as the mystery box, perk machines and Pack-a-Punch

**Extras**

- **Full special weapon**: Specialist weapon is always charged
- **Steady aim**: Tighter shots from the hip
- **Third person**: See yourself from behind
- **Invisible body**: Nobody can see you
- **Hide game display**: Comes back while the menu is open

**Bonus skills**

- **All on**
- **All off**
- Each one on its own: aim faster, swap guns faster, shoot while sprinting, ready after sprinting, move faster, climb over faster, safer falls, blast protection, less flinching, quiet footsteps

**Perks**

- **Give all perks**: All nine, on any map
- **Random perk**: One you do not have yet
- **Remove all perks**
- **No perk limit**: Buy more than four from the machines
- Each perk on its own: Juggernog, Quick Revive, Speed Cola, Double Tap, Stamin-Up, Mule Kick, Deadshot, Widow's Wine, Electric Cherry, and any others the map has

**Points**

- **Extra points on kills**: 100 more for every zombie
- **Points every second**: 100 points a second
- **Auto spend**: Buys perks, ammo and more for you *(page)*
- **Give 1,000**
- **Give 10,000**
- **Give 100,000**
- **Max points**
- **Take points** *(page)*

**Auto spend**

- **Spend on everything**: Turns all four on or off
- **Perks**: Juggernog first, up to your perk limit
- **Pack-a-Punch**: 5,000 for the gun in your hands
- **Ammo**: When you are down to your last clip
- **Doors**: Cheapest first
- **Always keep**: Never goes below this. Select to change

**Take points**

- **Take 1,000**
- **Take 10,000**
- **Take all**

**Weapons**

- **Give a gun**: Pick any gun on this map *(page)*
- **Wonder weapons**: Ray Gun and this map's special guns *(page)*
- **Pack-a-Punch**: Upgrades the gun in your hands
- **Alternate ammo**: Blast Furnace, Dead Wire and more *(page)*
- **Camos**: Paint the gun in your hands *(page)*
- **Fill all ammo**
- **No recoil**: If Hold aim still kicks, try Locked
- **Guns you can carry**: For everyone. Select to change
- **Drop held gun**: Throws it on the floor
- **Remove held gun**

**Give a gun**

- **Random gun**
- **Gun roulette**: A new random gun every 20 seconds
- **Rifles**: every gun of that kind on this map
- **SMGs**: every gun of that kind on this map
- **LMGs**: every gun of that kind on this map
- **Shotguns**: every gun of that kind on this map
- **Pistols**: every gun of that kind on this map
- **Special and equipment**: every gun of that kind on this map

**Wonder weapons**

- **Give them upgraded**: Pack-a-Punched, if it can be
- The Ray Gun and this map's own special guns

**Alternate ammo**

- **Random**: Goes on the gun in your hands
- **Remove**
- Each alternate ammo type on this map, such as Blast Furnace and Dead Wire

**Camos**

- **Random camo**
- **Disco camo**: A new camo again and again
- **No camo**
- Every camo in the game's list

**GobbleGums**

- **Press to use**: You choose when to set these off; every gum of that kind
- **Timed**: Work straight away for a while; every gum of that kind
- **Lasts for rounds**: Work straight away for some rounds; every gum of that kind
- **Automatic**: Go off by themselves when needed; every gum of that kind
- **Random gum**
- **Gum roulette**: A new random gum every minute
- **Remove gum**

**Zombies**

- **Left this round**
- **Kill all**
- **Freeze**
- **One-hit kills**: Normal zombies only
- **Zombie speed**: Select to change
- **Slow motion zombies**
- **Tricks**: Launch, behead, move, chain reaction *(page)*
- **Looks**: Tiny, giant or invisible *(page)*
- **Spawning**: Stop, speed up or never end *(page)*
- **Rounds**: Skip forward or back *(page)*

**Zombie tricks**

- **Launch all**: Kills them and sends them flying
- **Popcorn**: Pops them up one after another
- **Behead all**: They keep walking for a moment
- **Turn into crawlers**
- **Bring to crosshair**
- **Line them up**: In a row in front of you
- **Circle around me**: Freeze them first if you like
- **Hold at crosshair**: They follow where you look
- **Chain reaction**: Zombies explode when they die

**Zombie looks**

- **Size**: Normal, tiny or giant
- **Invisible zombies**: You can still hear them coming

**Spawning**

- **Spawning**
- **Fast spawns**: No gap between zombies
- **No break between rounds**: The next round starts at once
- **Endless horde**: The round never ends

**Rounds**

- **Current round**
- **Finish this round**: Kills what is left and moves on
- **Next round**
- **Skip 5 rounds**
- **Skip 10 rounds**
- **Back 1 round**
- **Back 5 rounds**
- **Go to a round**: 1, 25, 50, 100 or 255 *(page)*

**Go to a round**

- **Go to round 1**
- **Go to round 25**
- **Go to round 50**
- **Go to round 100**
- **Go to round 255**

**Map**

- **Turn on power**
- **Open all doors**
- **Open all barriers**: Lets zombies straight in
- **Prices and box**: Free shopping, mystery box, gums *(page)*
- **Power-ups**: Drop anything, any time *(page)*
- **Gravity**: Select to change
- **Game speed**: Select to change
- **Match**: Respawn players, restart, end *(page)*

**Prices and box**

- **Free shopping**: Wall guns, ammo, perks, Pack-a-Punch
- **Free mystery box**
- **Box never moves**: No more teddy bears
- **Cheap gum machines**: Same price as a fire sale

**Power-ups**

- **Drop a power-up**: Lands right in front of you *(page)*
- **Drop one of each**: In a circle around you
- **Always Insta-Kill**
- **Always Double Points**
- **Power-up rain**: One near you every few seconds
- **Lucky kills**: Kills often drop a power-up
- **Drops never vanish**: Only drops from this menu

**Drop a power-up**

- Each power-up on this map, such as Insta-Kill

**Match**

- **Respawn dead players**
- **Restart match**: Starts this map again
- **End game**: Ends the match straight away

**Easter eggs**

- **Parts left**: Shield and quest parts to build with
- **Collect all parts**: Then build them at a workbench
- **Go to next part**: Select again for the one after
- **Go to next workbench**: Select again for the one after
- **Hidden songs**: Play this map's secret music *(page)*
- **Stop the song**

**Hidden songs**

- The hidden songs on this map

**Toys**

- **Special bullets**: Explosive, Ray Gun, teleport *(page)*
- **Force field**: Kills anything that gets close
- **Aimbot**: Aimbot, aim lock, death stare *(page)*
- **Super punch**: Melee sends zombies flying
- **Ground slam**: Press crouch in the air
- **Strikes**: Airstrike, black hole, shockwave *(page)*
- **Clones and pets**: A copy, a bodyguard, a pet crate *(page)*
- **Portals**: Walk in here, come out there *(page)*
- **Challenges**: Gun game, meteors, surprises *(page)*
- **Crate park**: Swings, coaster, flying saucer *(page)*

**Special bullets**

- **Explosive bullets**: Every shot clears the area it hits
- **Ray Gun bullets**: Maps with a Ray Gun. Can hurt you
- **Teleport bullets**: Go wherever you shoot
- **Grapple bullets**: Pulls you towards your shot

**Aimbot**

- **Aimbot**: Hold aim or fire. Any zombie, any side
- **Aim lock**: Hold aim to snap to the nearest head
- **Death stare**: Zombies you look at drop dead

**Strikes**

- **Airstrike**: Hits where you are looking
- **Black hole**: Pulls zombies in, then explodes
- **Shockwave**: Spreads out from where you stand
- **Earthquake**

**Clones and pets**

- **Spawn a clone**: A copy of you. Lasts 30 seconds
- **Clone bodyguard**: Stands there and kills for 30 seconds
- **Pet crate**: Follows you and takes out zombies

**Portals**

- **Place first portal**: Where you are standing
- **Place second portal**: Walk under either crate to travel
- **Remove portals**

**Challenges**

- **Gun game**: A new random gun every five kills
- **Keep moving**: Standing still for two seconds hurts
- **Surprise me**: Something random every 30 seconds
- **Meteor shower**: Crates fall from the sky and explode

**Crate park**

- **Get on or off**: Or hold use next to the ride
- **Swing ride**: Six swings flying round a tall pole
- **Giant swing**: Swings higher every time
- **Merry-go-round**: Slow and steady, six seats
- **Ferris wheel**: Six cabins and a good view
- **Drop tower**: Slow up, very fast down
- **Roller coaster**: Four cars on a hilly loop
- **More builds**: Flying saucer, sky base, trampoline *(page)*
- **Remove the ride**: Everyone goes back where they got on

**More builds**

- **Flying saucer**: Get on, hold sprint to fly
- **Sky base**: A crate floor in the sky. Use it outdoors
- **Trampoline**: Appears in front of you
- **Crate orbit**: Spinning crates that wreck zombies
- **Power-up fountain**: Just for show

**Players**

- **Everyone**: Change the whole team at once *(page)*
- A page for each player, with everything from My player plus Weapons, GobbleGums and Pranks

**Everyone**

- **Give them something**: Points, perks, guns, ammo *(page)*
- **Revive**
- **Bring to me**
- **Launch into the air**: Straight up
- **God mode on**
- **God mode off**
- **Infinite ammo on**
- **Infinite ammo off**

**Give everyone**

- **Give 10,000 points**
- **Give all perks**
- **Give everyone my gun**
- **Pack-a-Punch held guns**
- **Fill all ammo**
- **Full health**: Heals the whole team
- **Random gun**: A different one each

**Pranks**

- **Slap**: Knocks them sideways
- **Spin them round**: Two seconds of dizziness
- **Drop a crate on them**: All shake, no damage
- **Launch into the air**: Straight up

**Settings**

- **Colour**: Select to change
- **Position**: Left, centre or right
- **Background**: How see-through the panel is
- **Moving effects**: Drifting edges and a glowing bar
- **On-screen counters**: Shown while the menu is closed
- **Safe while open**: No damage while the menu is up
- **Menu sounds**
- **Clear clan tag**: Removes the tag next to your name. **Changes your real account**
- **Turn everything off**: Back to a normal game

## Credits

- The language engine that Pingu's Compiler uses is from [T7 Compiler](https://github.com/shiversoftdev/t7-compiler), by Serious. It is not included here: the setup step gets it from there.
- `inject.py` in the menu folders and `MP Unlock Test\inject.bat` are the older way to inject, and are not needed. They use [acts](https://github.com/ate47/atian-cod-tools) by ate47, and Python.
- The challenge unlock started from a function in another Black Ops III menu.
