# Playerbot Control 1.4.1

<div align="center">

![Interface Version](https://img.shields.io/badge/Interface-30300-blue)
![WoW Version](https://img.shields.io/badge/WoW-3.3.5a-orange)
[![Version](https://img.shields.io/badge/Version-1.4.1-green)](https://github.com/EvilTactician/PlayerbotControl)
[![License](https://img.shields.io/badge/License-MIT-yellow)](LICENSE)

**A World of Warcraft 3.3.5a addon with a small, clean control bar for your
[playerbots](https://github.com/mod-playerbots/mod-playerbots), for realms running
[mod-multibot-bridge](https://github.com/Wishmaster117/mod-multibot-bridge).**

</div>

It keeps the handful of orders you give every day one click away, and always shows what your bots were
last told. Orders go to the server through mod-multibot-bridge, so nothing is typed into chat and no bot
is whispered.

- **Follow or Stay** and **Passive or Active** are single buttons that show the current mode, with a
  coloured glow so you can tell at a glance.
- **Attack** and **CC** work on whatever you have targeted, in a party or a raid.
- **Careful pull** has your tank pull the target back to you while everyone else waits.
- **Group Actions** and **Upkeep** hold the less frequent orders: drink, release, revive, roll, reset,
  maintenance, autogear, sell, trade, level sync and raid tokens. A bot's bags can be opened to sell or
  trade single items.
- **Party** looks after your altbots: bring a few in with one click, park them at an inn or in your guild
  house, or log them out, without touching random bots or other players.
- The bar can be moved anywhere, resized, hidden from a minimap button, and every button can be switched
  off.

Open the options with `/pbc`, or right-click the minimap button or the grip on the left of the bar.

## Screenshots

<table>
<tr>
<td align="center" valign="bottom"><img src="Screenshots/Bar.png" alt="The bar with every group closed"><br><sub>The bar, groups closed. Follow / Stay and Passive / Active sit on the bar itself.</sub></td>
<td align="center" valign="bottom"><img src="Screenshots/BarFlee.png" alt="Movement and Combat opened, bots fleeing"><br><sub>Movement and Combat opened with a right-click, bots fleeing (red).</sub></td>
<td align="center" valign="bottom"><img src="Screenshots/BarOpen.png" alt="Every group opened"><br><sub>Every group open.</sub></td>
</tr>
</table>

<p align="center"><img src="https://github.com/user-attachments/assets/fa3f6539-c705-4a79-90ec-99ba5e31ef7f" alt="A bot's Sell window with tabs, search and its bags grouped by kind of item" width="400"><br><sub>The Sell and Trade window, with tabs, search and the bags grouped by kind of item.</sub></p>

<p align="center"><img src="Screenshots/OptionsAltbots.png" alt="The Altbots options page" width="640"><br><sub>The Altbots page, with your altbots and two Quick group lists.</sub></p>

## What's on the bar

The bar has one button per group.

- **Movement** and **Combat** show their toggle on the bar. **Left-click** uses it, **Shift-click** repeats
  its current order for bots that just joined, and **right-click** shows or hides the group's other
  buttons above it.
- **Group Actions**, **Upkeep** and **Party** have a plain group button. Right-click it (or left-click) to show or
  hide the group's buttons, like the two toggles.

Groups you leave open stay open. Anything that can't be undone asks first.

### Movement

| Button | What it does |
| --- | --- |
| **Follow / Stay** (on the bar) | Tells the bots in your group to follow you or to stay where they are. Green glow: following. Orange: staying. Red: fleeing. |
| **Flee** | Your bots run to you and ignore enemies until you order Follow or Stay. |
| **Summon** | Brings the bots in your group to you. |

### Combat

| Button | What it does |
| --- | --- |
| **Passive / Active** (on the bar) | Passive bots don't fight. Blue glow: passive. Red: active. |
| **Attack my target** | Your bots attack what you have targeted. It also puts the Skull marker on it, which you can switch off in the options. |
| **Careful pull** | Your tank pulls the target from range and brings it back to you. Left-click: careful pull. Everyone else stays where they are and holds fire, healers included, until the tank is back near you in combat; then the group fights at your spot. Stand still while it runs: you are the spot they come back to. If the tank isn't back within 20 seconds, the group is released anyway. Right-click: pull. Everyone else holds fire until the tank is in combat, then joins in from where they are. Shift-click with one of your bots targeted: that bot is your puller from now on (its name shows in its class colour), instead of every tank in the group. Shift-click with yourself targeted makes you the puller: every bot stays where it is and holds fire, and no bot pulls. You pull, and the group is released once you're back near it in combat (left-click) or as soon as you're in combat (right-click, for quicker fights, a rogue opener or setting up CC); after 30 seconds it's released anyway. Shift-click with no bot targeted goes back to all tanks. The orders go out together, held first and Skull last, because Playerbots sends every bot after whatever carries the Skull. A target that already has the Skull isn't pulled. |
| **CC my target** | Puts the Moon marker on your target; bots that can crowd control keep it controlled. Right-click takes the marker off. |

### Group Actions

| Button | What it does |
| --- | --- |
| **Drink** | Bots that are short of mana sit down to drink. Not while mounted or in combat. |
| **Release** | Dead bots release their spirit to the nearest graveyard. Shift-click: bots that released come back to life at the graveyard's spirit healer. |
| **Roll** | Every bot in your group rolls 1-100. |
| **Reset** | For bots that are stuck. Left-click: they drop what they're doing and start over. Shift-click: resets their AI to its default strategies, after asking, then saves them as they are (see [Saving bots](#saving-bots)). |

### Upkeep

| Button | What it does |
| --- | --- |
| **Maintenance** | Playerbots' maintenance for every bot in your group: repairs, reagents, food, ammo, spells and the like. The server allows four bots per ten seconds, so the number on the button counts down. Shift-click: Autogear. |
| **Autogear** | Gives every bot in your group new gear for its level from the server's item pool, within the server's limits. Replaces what they wear, so it asks first. It's Shift-click on Maintenance; tick **Separate Autogear button** on the Buttons page to have it as its own button instead. |
| **Sell** | Each bot sells to a vendor it is standing next to. Left-click: grey items only. Shift-click: everything the bots count as vendor trash, after they equip upgrades from their bags; asks first. Right-click: opens the bags of the bot you have targeted, to sell items one by one (see [Bag window](#bag-window)). |
| **Trade** | Opens a trade with the bot you have targeted and shows its bags. Click an item and the bot puts it in the trade window. A bot on Passive can't answer a trade, so the addon checks first and tells you to set your bots Active. If a bot still hasn't answered after 5 seconds, the trade request is cancelled so you aren't left stuck. |
| **Level sync** | Runs mod-levelsync's level sync (`.levelsync level on`). Only shown when the server has the module. |
| **Raid tokens** | mod-token-turnin. Left-click: check what would be redeemed, changing nothing. Shift-click: redeem, after asking. Only shown when the server has the module. |

### Party

Altbots are characters you have manually created, on your own account or another, linked account. The
server can't tell them apart from random bots, so you list their names in the options (see
[Altbots](#altbots)).

| Button | What it does |
| --- | --- |
| **Quick group** | Left-click: Quick group 1. Right-click: Quick group 2. Brings in the bots on that list: logs in the ones that are offline (they join you by themselves) and invites the ones that are online, such as parked ones. Turns your party into a raid when a sixth member needs it. If a bot is stuck in another group without you, a game master's Quick group frees it (`.group remove`) and invites it again; otherwise it tells you which bot is stuck. |
| **Park altbots** | Your listed altbots in the group stay where they are and leave the group, but stay online, for example at an inn. Random bots and players carry on as before. Each parked altbot is saved once it's on Stay. **Shift-click** sends your altbots to their spots in your guild house instead (see [Guild house](#guild-house)). |
| **Logout altbots** | Left-click: your listed altbots in the group leave it and log out. Parked altbots, random bots and players aren't affected. Right-click: every bot that is yours logs out, in your group or not, parked ones included; random bots aren't yours and stay. Both ask first, and save each bot before it logs out. |
| **Reset raid lockouts** | Removes raid and dungeon lockouts, except for the instance each character is in. This covers normal dungeons too. Left-click: you and every bot in your group. Shift-click: you and everyone in your group, players too. Uses `.instance unbind all` if you're a game master, otherwise `.levelsync unbindall`. Asks first, naming everyone it will reset, and prints one line with the total. |

Park, Logout and inviting need you to be the group leader. Shift-click Park doesn't.

A **?** on Follow / Stay or Passive / Active means no order has been given yet this session, so the addon
doesn't know the mode. Leaving your group clears both.

Playerbots switches passive off whenever bots are told to follow or stay. While the Passive button is on,
the addon puts it straight back, so the button stays right.

## Options

Under **Interface > AddOns > Playerbot Control**, or `/pbc`:

- **Size**: scale the bar from 50% to 200%.
- **Show the bar**: the minimap button and `/pbc toggle` switch this too.
- **Lock the bar in place**: hides the grip on the left of the bar. Unlocked, drag the grip to move it.
- **Open groups downwards**: a group's buttons appear below the bar instead of above it.
- **Show the minimap button**: left-click it to show or hide the bar, right-click it for the options, drag
  it to move it around the minimap.
- **Reset position**: puts the bar back in the middle of the screen.
- **Attack also marks the target with Skull**
- **Confirm orders in chat**: off by default. Failures are always printed, with the reason.
- **Buttons** page: switch each button on or off. A group with no buttons left disappears. **Separate
  Autogear button** gives Autogear its own button in Upkeep, even with Maintenance switched off.
- **Altbots** page: your name lists. They belong to the character you're playing.
- **Guild house** page: a spot in your guild house for each altbot.

### Altbots

- **Altbots:** every altbot you might group with. Park altbots and Logout altbots act on these names when
  they're in your group.
- **Quick group 1** and **Quick group 2:** two small sets you often group with. Left-click Quick group for
  the first, right-click for the second.

Type one name per line. Commas or spaces between names work too, capitals don't matter, and changes are
saved as you type. A name can be on more than one list.

### Guild house

Only with [mod-guildhouse](https://github.com/EvilTactician/mod-guildhouse) 1.0.13 or later on the server,
and a guild that has a guild house.

The **Guild house** page has a menu for each name on your Altbots list, with the spots in the guild house.
A spot another altbot has is greyed out. **Shift-click Park altbots** then sends every altbot with a spot to
the guild house, where it stays until you invite it again:

- Altbots in your group leave it first, and parked ones go straight there.
- Offline ones log in one at a time. Playerbots puts each in your group for a moment, so they're skipped
  while your group is full, you're in combat, or you're in a dungeon, raid or battleground.
- Altbots set to None are left as they are.

The server says in chat how it went and names any altbot it skipped. An altbot you take off the Altbots list
gets its spot back when you add it again, unless you gave the spot to another one.

### Bag window

Right-click Sell or click Trade with one of your bots in your group targeted. The window lists the bot's
bags; click an item to sell or trade that stack. **Refresh** reads the bags again; after selling, the window reads them again by itself once you stop clicking.

- **Sell** sells to the vendor the bot is standing next to. Rare and better items, and soulbound gear,
  ask first. The bot's buyback list is shown along the bottom: click an item there to buy it back.
- **Trade** needs the bot within trading range. The window closes with the trade; accept the trade
  yourself when you're done.
- **Enchanting a bot's gear.** A soulbound weapon or armour piece from the bot's bags goes in the trade's bottom
  "will not be traded" slot, so you can enchant it; the bot keeps it. The slot holds one item at a time. Needs
  mod-multibot-bridge from 22 December 2026 or later (older versions refuse soulbound items in a trade). Worn
  gear can't go in a trade, and bots re-equip anything better from their bags within seconds, so enchant
  bags only. From level 60 (`Playerbots.MinEnchantingBotLevel`), **Maintenance** and **Autogear** enchant a
  bot's worn gear for free.

Tabs split the bags into **All**, **Gear**, **Consumables**, **Trade goods**, **Quest**, **Junk** (grey items)
and **Other**, each with a count; All groups the items under headings. The search box filters by name. Items
are sorted by quality, then name, and each window remembers the tab you used last.

In the Sell window:

- **Sell shown** sells everything the tab and search show, after asking (with the total).
- **Suggested** lists what the bot most likely doesn't need: grey items, consumables 10 or more levels below
  it (not sharpening stones, weightstones, oils or poisons, which bots use), and trade goods (switch those off under Behaviour in the options, to trade them to yourself instead).
  **Clean up** sells them all, after showing the list.
- **Quest**: **Destroy shown** destroys quest items, after showing the list. Many can't be sold.
- Clicking any single item that can't be sold offers to destroy it instead, in every tab. An item one of the
  bot's active quests still needs is kept, with a line in chat saying so (needs mod-multibot-bridge from
  25 December 2026 or later, which refuses to sell such items).
- Protected items are never suggested or sold in bulk: rare and better, soulbound gear, the Hearthstone,
  and your **keep list**. Alt-click an item to put it on the keep list, or take it off; kept items show a lock.

Bulk selling and destroying is paced (the bridge allows 8 every 2 seconds) and ends with one line in chat.
The bar's Sell button is unchanged: clean-up only ever happens from this window.

### Saving bots

Playerbots keeps a bot's settings (strategies, shooting range and the like) in memory and only writes them
to its database at certain moments, such as a whispered strategy change. Logging a bot out doesn't save
them, and a reset or leaving the group wipes what was saved, so a bot could come back on its defaults.

So the addon saves bots itself: before **Logout altbots** logs them out, after **Park altbots** puts Stay
back on, and after **Reset** (Shift-click) resets their AI. The bridge has no plain save, so the addon adds
the Hearthstone to the bot's always-loot list and takes it off again straight away; any change to that
list makes Playerbots save the bot. The list ends as it was, and a Hearthstone never drops anyway. This
needs the bridge's `LOOT_RULE_ITEM_V1`; without it bots simply aren't saved. If a bot can't be saved
(for example because it's dead), the addon says so in chat.

Passive is taken off a bot just before it's saved, so it's never saved: a bot always comes back Active.
A passive bot ignores almost everything, trades included, so one that came back passive could leave you
stuck "already trading" until you log out. Stay and Follow are kept, so parked bots still stay put.

### Key bindings

Under **Key Bindings > Playerbot Control** you can set keys for Follow / Stay, Flee, Summon,
Passive / Active, Attack my target, Careful pull, Pull and CC my target. None are set by default. A key does what a left-click
on the button does, and works even while the bar or that button is hidden. The Group Actions, Upkeep and Party
buttons have no keys on purpose: they're better used with care.

| Command | What it does |
| --- | --- |
| `/pbc` | Opens the options. |
| `/pbc toggle`, `/pbc show`, `/pbc hide` | Shows or hides the bar. |
| `/pbc lock`, `/pbc unlock` | Locks or unlocks the bar. |
| `/pbc reset` | Puts the bar back in the middle of the screen at normal size. |
| `/pbc status` | Says whether mod-multibot-bridge answered, and whether mod-levelsync and mod-token-turnin were found. |

## Requirements

On the realm:

- **[mod-playerbots](https://github.com/mod-playerbots/mod-playerbots)**, with the AzerothCore fork it
  needs.
- **[mod-multibot-bridge](https://github.com/Wishmaster117/mod-multibot-bridge)** by Wishmaster117,
  unmodified. Every button except CC needs it. A button the server's version of the bridge doesn't support
  is left off the bar. Selling and trading work with the bridge from before and after its December 2026
  change (bridge PR #65), which checks each sale and the exact stack being sold or traded.

On your client:

- Nothing else. [MultiBot-Chatless](https://github.com/Wishmaster117/MultiBot-Chatless) isn't needed, but
  the two can run side by side: they share the bridge and ignore each other's messages.

Optional, on the realm. Without them their buttons stay hidden. The addon checks for them after logging in and when
you join a group, and remembers what it found for each realm, so the buttons show at once next time and a
module already found isn't checked again. If a command is turned down (say the module was removed), the
button is hidden again until a check finds the module. A button you switched off isn't checked.

- **[mod-levelsync](https://github.com/Lichborne-AC/mod-levelsync)**: the Level sync button, and Reset
  raid lockouts for players without game master rights (needs `LevelSync.AllowRaidUnbind = 1`).
- **[mod-token-turnin](https://github.com/Zerathane/mod-token-turnin)**: the Raid tokens button.

Server settings some buttons depend on, all in `playerbots.conf`:

- **Autogear:** `AiPlayerbot.AutoGearCommand = 1`, and `AiPlayerbot.AutoGearCommandAltBots = 1` for it to
  work on altbots. `AiPlayerbot.AutoGearQualityLimit` and `AiPlayerbot.AutoGearScoreLimit` set what the
  bots can get.
- **Maintenance:** `AiPlayerbot.MaintenanceCommand = 1`.
- **Quick group:** your altbots must be ones Playerbots lets you control (`AiPlayerbot.AllowAccountBots`,
  `AiPlayerbot.AllowGuildBots` or linked accounts), and `AiPlayerbot.MaxAddedBots` limits how many can be
  online at once.

## Installation

**[Download the latest version](https://github.com/EvilTactician/PlayerbotControl/archive/refs/heads/main.zip)**

1. Open the downloaded `PlayerbotControl-main.zip`. Inside is a folder called `PlayerbotControl-main`, and
   inside that is the `PlayerbotControl` folder: that's the one you need. The outer folder is just
   GitHub's packaging.
2. Copy that inner `PlayerbotControl` folder into `World of Warcraft\Interface\AddOns`. It must keep that
   exact name, so `Interface\AddOns\PlayerbotControl\PlayerbotControl.toc` is where the files end up, not
   inside a `PlayerbotControl-main` folder.
3. Restart the game. A `/reload` isn't enough the first time, because the game only finds new addons
   when it starts.

## Performance

- The addon sends a message only when you click a button. After you log in it sends one hello to the
  bridge and one check each for mod-levelsync and mod-token-turnin, and hides what the server says back.
  Joining a group checks again, only for a module that hasn't been found. It never polls the server.
- Nothing runs every frame. A timer runs for a few seconds after a click, to notice an order the server
  didn't answer.
- Orders are addon messages that the bridge takes before anyone could see them. Bots aren't whispered and
  don't answer in chat, so chat modules such as mod-llm-chatter have nothing to react to.
- The one exception is Shift-click Sell: the bridge has no order for "equip your upgrades", so the addon
  says `equip upgrade` once in party or raid chat before selling.
- Level sync, Raid tokens and Reset raid lockouts are server chat commands. The server takes a command before anyone
  sees it; what the module prints in reply is its own output.
- CC is a raid marker and sends no order at all.

## Versions

| Version | What's in it |
| --- | --- |
| 0.1.x | The bar, its options, the minimap button, and the Movement and Combat buttons. |
| 0.2.x | Group (Drink, Release, Revive, Roll, Reset) and Upkeep (Maintenance, Autogear, Sell, Level sync, Raid tokens). |
| 0.3.x | Party: your altbot lists, Quick group, Park altbots, Logout altbots, resetting dungeons and raid lockouts. |
| 0.4.x | Key bindings for Movement and Combat, unbound by default. |
| 1.0.0 | Everything above, tested. The first full release. |
| 1.0.1 | Reset raid lockouts recognises a server that lets players use dot commands but not `.instance unbind`, and falls back to mod-levelsync at once. |
| 1.0.2 | Quick group checks every invite: it frees a bot stuck in another group (game masters), names it otherwise, and only lists bots it actually invited. |
| 1.1.x | Careful pull and Pull, with key bindings. |
| 1.2.x | Faster Careful pull and a chosen puller; Trade and a bag window to sell single items, with buyback; module checks remembered per realm; Logout of every bot; Autogear on Maintenance, Revive on Release; Reset dungeons removed (Reset raid lockouts covers it); bots saved before logging out and after a park or AI reset (1.2.3); you as the puller (1.2.4); Passive never saved, and Trade checks for it (1.2.5); unanswered trades cancelled (1.2.6). |
| 1.3.x | Bag window with tabs, search, Sell shown, a Suggested tab with Clean up, Destroy for quest items and a keep list; enchanting soulbound gear from a bot's bags in the Trade window (1.3.7–1.3.8). |
| **1.4.x** (now) | Shift-click Park altbots sends them to spots in the guild house, with a Guild house options page. |

## Things to know

- **Whose bots:** the bridge only lets you command bots that are yours, or random bots in your group.
  Orders go to those bots in your party or raid, not to bots outside it.
- **The mode is what you last ordered.** The addon doesn't ask the server what each bot is doing. If
  something else changes a bot's orders (another addon, a chat command), the buttons won't know. Shift-click
  a toggle to repeat its order.
- **Attack mid-fight:** bots already attacking your target don't need the order, so nothing is printed
  when they turn it down.
- **After logging in** the mode isn't known until you give an order. A `/reload` keeps it.
- **Sell and gear a bot can't wear yet:** Shift-click Sell sells what Playerbots sees no use for. That
  includes soulbound gear a bot is still too low level to wear, even if it would be an upgrade later.
  Left-click only sells grey items and can't touch such gear.
- **Sell needs a vendor in reach:** each bot must be within talking distance of a vendor. Bots too far
  away are named in chat.
- **Park and the rest of the group:** the bridge has no Stay for a single bot. So Park tells the whole
  group to stay, removes the altbots, then gives everyone left the order they had before (Follow, unless
  they were staying). Random bots briefly stop, then carry on.
- **Careful pull and Pull** use Playerbots' own tank pull, so the tank (or your puller) needs a ranged pull it can use
  (a gun, bow or thrown weapon, or its class's ranged pull) and Playerbots' `pull` strategy, which tanks
  have by default. Playerbots only lets tanks use it, so a bot puller must have a tank strategy; anyone
  else can pull by making themselves the puller. Bots set to Passive won't pull, so set them Active first. The first pull asks the bridge for each member's strategy
  list to find the tanks, the same way Playerbots does; later pulls go out at once.
- **A puller with a bow, gun or crossbow needs fitting ammo.** Without it, Playerbots refuses the pull
  ("Can't perform pull action 'shoot'"), and a Careful pull holds the group until it's released after
  20 seconds. Thrown weapons and wands need none.
- **A puller with a bow or gun walks into melee instead of shooting?** That's Playerbots from before
  10 December 2026 ([#3050](https://github.com/mod-playerbots/mod-playerbots/pull/3050)), which used the
  bot's shooting range of 5 yards (whisper it `range ?` to check) instead of Shoot's own. Update
  Playerbots, or whisper the bot `range shoot 30`, then `co +pull`. Playerbots doesn't save a range by
  itself; the `co +pull` (a strategy the tank already has) makes it save the bot's settings, so the range
  survives logging out. After that the addon keeps it saved (see [Saving bots](#saving-bots)); after a
  reset done some other way, whisper `co +pull` again.
- **CC** relies on Playerbots' default crowd control marker (Moon). If you changed a bot's `rti cc`, mark
  with that one instead.
- **Raid markers** need leader or assistant in a raid; in a party anyone can set them.
- **Bridge updates:** the bridge's messages can change between its versions. The addon checks what the
  server says it supports, but a large bridge update may need a matching update here.

## Credits

- [mod-multibot-bridge](https://github.com/Wishmaster117/mod-multibot-bridge) and
  [MultiBot-Chatless](https://github.com/Wishmaster117/MultiBot-Chatless) by Wishmaster117: the bridge this
  addon talks to, and the addon whose ideas it borrows.
- [mod-playerbots](https://github.com/mod-playerbots/mod-playerbots) for the bots themselves.
