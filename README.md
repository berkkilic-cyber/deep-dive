# Deep Dive

A Roblox diving simulator. Train your Lungs, dive for treasure and sea creatures, fill your
aquarium, and rebirth to go further: from a quiet Lake, through the River, Sea, Ocean,
Deep Ocean and Abyss, all the way down to the Lost City.

All code is Luau, managed with [Rojo](https://rojo.space) so it lives in Git instead of inside
a Studio file. The whole map is built by scripts, so the game runs in a brand new empty place.
Real 3D models from the Roblox Creator Store are used wherever you add their IDs
(see [MODELS.md](MODELS.md)); everything else uses simple built-in placeholders.

## How to play

1. **Train**: the hub has a **training area** with 8 stations side by side. Stand on a
   station and you train your **Lungs** by yourself. Bonus bubbles (x2, x4, x10) pop up on
   screen: click them for a boost. Stations: x1 (free), x2 (2 rebirths), x4 (4), x8 (6),
   x16 (8), and x25 / x50 / x100 with Robux passes. There is no
   train button: follow the big TRAINING sign and light beams in the hub. **RUN** (or R)
   switches running on and off.
2. **Dive**: go to a world (walk into its portal in the hub, or use **WORLDS**), jump off the
   dock. **Diving is automatic**: you sink as deep as your Lungs allow, stay down there, and float
   back up by yourself before your air runs out. Tap **SURFACE** (or Q) to come up early, and
   **DIVE!** to go again while floating. The deeper you go the better the loot.
3. **Grab loot**: tap glowing **treasure** to grab it (or swim into it). Tap **creatures** to
   harpoon them: big ones need a few taps (a better harpoon needs fewer, never more than 30).
   A couple of easy fish always swim right beside your way down. Deep and rare creatures swim
   faster, so they take a steadier aim. Every creature rolls
   **rarity**, **size** and maybe a **mutation**, and a card shows the odds ("1 in 2,500").
4. **Get back up**: your **air** drains (faster when deep). Reach the surface before it runs
   out or you black out and drop half this dive's loot. (With the Air Refill product set up,
   you get a few seconds to buy more air and keep everything.)
5. **Aquarium and cash**: treasure becomes cash the moment you surface. Creatures go in your
   net: **carry them to your own aquarium** in the hub (a marker shows which tank is yours) and
   they start earning cash every second ("+$" pops over it). Everyone's tank stands side by side. **Upgrade your aquarium** with cash in the AQUARIUM panel: 7 tiers
   (Glass, Big, Coral, Reef, Ocean, Royal, Atlantis) give more slots, up to x64 income, and
   a fancier tank (plants, coral, bubbles, glowing trim, gold, rainbow). Kept when you rebirth.
6. **Upgrade**: the **DIVE SHOP stall** in the hub sells, for cash, trainers (more Lungs per tap), air tanks (more air),
   flippers (swim faster) and harpoons (fewer taps, longer reach, more luck). The **SHOP**
   button on screen is the Robux shop.
7. **Rebirth**: when your Lungs hit your limit, **REBIRTH**. You lose Lungs, cash and gear,
   keep your aquarium, Luck Potions and collection book, and get a bigger training
   multiplier (x1.5, x2, x3, x4 ... up to x10 at the max of 10 rebirths), new training stations, a higher Lung limit
   and the next world.

| Rebirths | Training | Lung limit | Opens |
|---|---|---|---|
| 0 | x1 | 1,000 | Lake |
| 1 | x1.5 | 2,500 | River (at 1,500 Lungs) |
| 2 | x2 | 6,000 | Sea (at 5,000 Lungs) |
| 3 | x3 | 15,000 | |
| 4 | x4 | 40,000 | Ocean (at 30,000 Lungs) |
| 5 | x5 | 100,000 | |
| 6 | x6 | 250,000 | Deep Ocean (at 200,000 Lungs) |
| 7 | x7 | 600,000 | |
| 8 | x8 | 1,500,000 | Abyss (at 1,000,000 Lungs) |
| 9 | x9 | 4,000,000 | |
| 10 (max) | x10 | no limit | Lost City (at 5,000,000 Lungs) |

Reasons to come back (all built in):
- **Welcome back**: your aquarium keeps earning while you're away (half speed, up to 8 hours).
- **Daily rewards**: a 7 day streak, ending with a Luck Potion on day 7.
- **Friends**: +10% luck for every friend in your server (up to +30%).
- **Group**: +5% luck and free Lungs every 10 minutes for members of your Roblox group.
- **Treasure Tide**: every hour, 5 minutes of x2 luck for the whole server, with a countdown.
- **Collection BOOK**: a page per world. Find every creature on a page for +10% cash forever.
- **Leaderboards** in the hub: deepest dive, most rebirths, richest aquarium, most liked aquarium.
- **VISIT**: see a random player's saved aquarium (even if they're offline) or one of the most
  liked, on the gallery stage in the hub. **LIKE** it once a day.
- **CODES**: free rewards. Change them in `Config.Codes`.
- Legendary or better catches, and every mutation, are announced to the whole server.

## First-time setup (once)

You need a Windows or Mac computer.

1. **Install Roblox Studio** from https://create.roblox.com and sign in.
2. **Install Rokit** (a small tool installer). Follow the one-line install at
   https://github.com/rojo-rbx/rokit, then close and reopen your terminal.
3. **Get this code**: on GitHub, green **Code** button, then **Download ZIP** (unzip it),
   or `git clone` it. Open a terminal in the `deep-dive` folder.
4. **Install Rojo** for this project:
   ```
   rokit install
   ```
5. **Install the Rojo plugin into Studio**:
   ```
   rojo plugin install
   ```
   Restart Studio if it was open.

## Running the game

1. In the `deep-dive` folder, start Rojo and leave the terminal open:
   ```
   rojo serve
   ```
2. In Studio, create a new **Baseplate** place (the game removes the baseplate by itself).
3. **Plugins** tab, click **Rojo**, then **Connect**.
4. Press **Play**. The first start takes a few seconds while the water and worlds are built.

Every change you save in `src/` shows up in Studio right away while `rojo serve` runs.

Other way, without the plugin: `rojo build -o DeepDive.rbxlx`, then open that file in Studio.

### Turning on saving

Saving, leaderboards and visiting offline aquariums need a published game:
1. **File > Publish to Roblox**.
2. **Home > Game Settings > Security**, turn on **Enable Studio Access to API Services**.
3. **Game Settings > Places**: set **Max Players** to 8 (there are 8 aquarium plots).

Until then everything still works in Studio; it just doesn't save.

## What to test (about 10 minutes)

Press Play and check each of these. If something looks wrong, tell me what you did and
what you saw (a screenshot of the **Output** window helps, View > Output).

1. **Tutorial**: a yellow banner at the top tells you what to do, with a glowing trail.
2. **Train**: walk down the yellow path behind the spawn to the glowing x1 station (big
   TRAINING sign and light beams). Standing on it your character pumps its arms, and the
   bottom says "TRAINING x1 +3 Lungs/s" and the Lungs number goes up by itself. Bubbles pop up
   every few seconds: click one for a boost. The other stations are grey with a lock.
3. **Go diving**: walk into the LAKE portal on the right side of the hub (or WORLDS > Lake > GO).
   You land on the shore next to the dock.
4. **Dive**: walk to the end of the dock and jump in. You sink by yourself; the AIR bar drains
   and the depth meter on the right goes down. You stop at the red "max" line (with few Lungs
   that's early, on purpose) and a message says to TRAIN to go deeper.
5. **Grab**: tap a glowing treasure. It flies to you and the BAG line goes up.
6. **Harpoon**: tap a fish or frog. A line shoots out; big ones show "1/3" and need more taps.
   A card pops up with its rarity, size and odds.
7. **Surface**: wait, and you float up by yourself when air gets low (or tap SURFACE).
   You see "+$..." and "Dive done!", and a green GO TO BASE button takes you home.
8. **Low air**: dive again and don't touch anything. When the air bar turns red you see
   "heading up!" and float to the top with your loot, without blacking out.
9. **Aquarium**: go back to the hub (BACK TO HUB portal or WORLDS > Hub). Your creatures
   swim in your tank with your name and $/s over it. Cash goes up every second.
   "+$..." floats up over your tank every second. Open AQUARIUM to see them and try SELL.
   Once you have $25K, press UPGRADE: the tank becomes a Big Tank with blue trim and
   seaweed, the slots go up by 3 and every creature earns x1.25.
10. **Shop**: tap SHOP: you're taken to the shop stall and the shop opens (walking up to the
    stall and pressing E opens it too). Buy the Snorkel in AIR TANKS. A yellow tank appears on your back
    and your next dive lasts longer.
11. **Book**: open BOOK. Creatures you caught show by name, the rest show "???".
12. **Rebirth**: to test fast, change `limit = 1000` to `limit = 20` in the first line of
    `Formulas.Rebirths` (src/shared/Formulas.luau), train to 20, open REBIRTH and press it.
    Put it back afterwards.
13. **Codes**: open CODES and type `DEEPDIVE`. You get $500. Typing it again says it's used.
14. **Visit**: press VISIT. Alone in Studio you see a demo aquarium on the purple gallery
    stage. Try LIKE (it says demo aquariums can't be liked) and LEAVE.
15. **Settings**: switch sounds, camera shake and flashes off and on.
16. **Two players**: Test tab > Clients and Servers > 2 Players > Start. Both tanks show side
    by side, and VISIT can show the other player's aquarium.

## Selling items (Robux) and the group bonus

The SHOP button on the screen is the Robux shop (passes on one tab, cash packs and boosts
on the other). Items without an ID show "SOON" and can't be bought.
**The full list of what to create, with names, prices and where to paste each ID, is in
[MONETIZATION.md](MONETIZATION.md).**

Group bonus: create a Roblox group and put its ID in `Config.GROUP_ID`. Members get +5% luck
and a FREE LUNGS button every 10 minutes.

## Carrying your catch

Creatures you catch go in your net (a bubble over your head). They only start earning when
you carry them to your own aquarium: walk up to your tank and they jump in. The net holds 6
(`Config.CARRY_LIMIT`), or 18 with the Big Net pass. The middle tanks are given out first.

## Test codes (owner only)

Type these in the CODES box to try later worlds without grinding. They work only for the
game's owner and inside Roblox Studio; normal players get "That code doesn't work."
Set `Config.TEST_CODES_ENABLED = false` to switch them off completely.

- `TESTRIVER`, `TESTSEA`, `TESTOCEAN`, `TESTDEEP`, `TESTABYSS`, `TESTCITY`: gives the rebirths,
  Lungs and some cash for that world. Then use WORLDS to go there.
- `TESTCASH` lots of cash, `TESTLUNGS` full Lungs, `TESTREBIRTH` +1 rebirth,
  `TESTGEAR` best gear, `TESTRESET` start again from zero.

(If the game is owned by a group instead of your own account, they work in Studio only.)

## Using real 3D models

See [MODELS.md](MODELS.md) for the list of models to grab from the Creator Store and how to
plug them in. **Safety:** free models sometimes hide harmful scripts. The game deletes every
script inside a model before using it, but still prefer models with no scripts or from
verified creators.

## Project layout

```
default.project.json    Rojo: maps the src/ folders into the Roblox game
src/shared/             ReplicatedStorage.Shared (server and client both read these)
  Config.luau           all tuning numbers, Robux IDs, codes, daily rewards, events
  Worlds.luau           the 7 worlds: depth, look, loot value, creatures and treasure
  Gear.luau             trainers, air tanks, flippers, harpoons (names, stats, prices)
  Rolls.luau            rarity / size / mutation chances and multipliers
  Formulas.luau         the rebirth table and all game math
  Assets.luau           Creator Store model IDs (0 = use the placeholder)
  ModelLib.luau         gets a real model or builds a placeholder creature / treasure
  Format.luau           1234 -> 1.2K
src/server/             ServerScriptService.Server
  init.server.luau      starts everything
  AssetLoader           loads the models from Assets.luau, deletes scripts inside them
  WorldBuilder, Decor, Build   the hub island, every world's water and decorations
  DataService           saving and loading
  PlayerState           luck, cash multiplier, $/s, stats shown to the player
  DiveService           diving: air, depth, loot spawns, grabbing, harpooning, blackouts
  AquariumService       the tanks in the hub and income every second
  TrainingService       training stations, bonus bubbles, Auto Train
  ShopService, TravelService, RebirthService
  RewardsService        offline earnings, daily rewards, potions, codes, Treasure Tide
  StoreService          game passes, developer products, group reward (see MONETIZATION.md)
  SocialService         friend and group luck
  LeaderboardService    the 4 boards in the hub
  VisitService          saved aquarium snapshots, random / top visits, likes
src/client/             StarterPlayerScripts.Client
  init.client.luau      builds the screen and its buttons
  Hud, TrainButton, DiveController (all the underwater controls and effects),
  Shop, Aquarium (aquarium + collection book), WorldsPanel, Rebirth, Store, Rewards,
  Codes, Visit, Settings, Tutorial, WorldFx (swimming fish, water colors, VIP door/tag,
  announcements), UiKit (UI helpers), Juice (shake, flashes, confetti, sounds)
```

## Balancing cheatsheet

- Every number lives in `Config.luau`, `Worlds.luau`, `Gear.luau`, `Rolls.luau` or `Formulas.luau`.
- Lungs per train = trainer power x rebirth multiplier x station (x1 to x100). A station
  trains 3 times a second (`STATION_TRAINS_PER_SECOND`); stations are in `Config.STATIONS`.
- Air = 10 seconds + air tank bonus. Deep water drains up to 2x faster (`DEEP_AIR_DRAIN`).
- With 0 Lungs you reach 25% of a world's depth; at its `fullDepthLungs` you reach the bottom.
- Loot is worth x1 near the surface and x3 at the bottom, times the world's `lootMult`.
- Harpoon taps = creature toughness / harpoon power (rounded up).
- Rarity: Common 70% x1, Uncommon 20% x2, Rare 7% x5, Epic 2.5% x15, Legendary 0.45% x50,
  Mythic 0.05% x250. Size: Tiny 15% x0.5, Normal 70%, Big 12% x2, Giant 3% x5.
  Mutation 2%: Golden x3, Glowing x5, Rainbow x10, Shadow x25. Luck multiplies the chance of
  everything better than Common / Normal / no mutation.
- Aquarium: 12 slots (+6 with the pass, + up to 28 from upgrades). When full, the weakest
  creature is sold for 60 seconds of its income. Upgrade tiers and prices: `Config.AQUARIUM_TIERS`.
- Offline earnings are added to your cash the moment you join (the pop-up just shows them).
- To wipe everyone's progress while testing, change `Config.DATASTORE_NAME`.

Ideas for later updates: Ice Sea or Alien Ocean worlds, trading, pets that follow you.
