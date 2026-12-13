# Deep Dive: what to sell and where to paste the IDs

The SHOP button on the screen opens the Robux shop. Until you paste an ID, an item shows
"SOON" and can't be bought, so nothing is broken before you set this up.
(The DIVE SHOP stall in the hub is separate: it sells gear for in-game cash.)

**Status (v22):** all 10 passes and 8 products below are already created in Creator Hub at
these prices, on sale, and their IDs are pasted into `src/shared/Config.luau`. Managed
(regional) pricing is off, so everyone pays the listed price. The steps below are only
needed if you add or recreate an item.

## How to create them

1. Publish the game (File > Publish to Roblox).
2. Go to https://create.roblox.com, open the game, then **Monetization**.
3. Create every **Pass** and every **Developer Product** from the tables below, with the
   name and price shown. Turn on "Item for sale" for each pass.
4. Copy each item's ID (the long number in its address).
5. Open `src/shared/Config.luau`. Paste pass IDs in `Config.GamePasses` (replace the `0`
   after the matching name). Paste product IDs in `Config.Products` (replace `id = 0`).
6. Save, publish again. The real prices from Roblox appear on the buttons by themselves.

## Passes (bought once, kept forever)

| Name on Roblox  | Price  | Name in Config.GamePasses | What it does                          |
|-----------------|--------|---------------------------|---------------------------------------|
| 2x Cash         | 299 R$ | DoubleCash                | Doubles all cash                      |
| 2x Luck         | 199 R$ | DoubleLuck                | Doubles luck (more rare catches)      |
| 2x Lungs        | 249 R$ | DoubleLungs               | Doubles Lungs from all training       |
| Auto Train      | 149 R$ | AutoTrain                 | Trains anywhere, even while diving    |
| Big Net         |  99 R$ | BigNet                    | Carry 18 creatures instead of 6       |
| Bigger Aquarium |  99 R$ | BiggerAquarium            | +6 aquarium slots                     |
| VIP             | 249 R$ | VIP                       | VIP chat tag, VIP lounge, +10% luck   |
| x25 Station     | 149 R$ | TrainX25                  | Opens the x25 training station        |
| x50 Station     | 299 R$ | TrainX50                  | Opens the x50 training station        |
| x100 Station    | 599 R$ | TrainX100                 | Opens the x100 training station       |

## Developer Products (can be bought again and again)

| Name on Roblox  | Price  | Name in Config.Products | What it does                                          |
|-----------------|--------|-------------------------|-------------------------------------------------------|
| Starter Pack    |  99 R$ | StarterPack             | Better air tank, $25K, a Luck Potion. Once per player |
| Handful of Cash |  49 R$ | CashSmall               | 15 minutes of the player's own income (at least $25K x their world) |
| Bag of Cash     | 129 R$ | CashMedium              | 1 hour of income (at least $120K x their world)     |
| Treasure Vault  | 399 R$ | CashHuge                | 5 hours of income (at least $750K x their world)    |
| 2x Cash Boost   |  39 R$ | MoneyBoost              | x2 cash for 30 minutes                                |
| Luck Potion     |  49 R$ | LuckPotion              | x3 luck for 30 minutes                                |
| Skip Rebirth    | 149 R$ | SkipRebirth             | Rebirth right away, keeps cash and gear               |
| Air Refill      |  25 R$ | AirRefill               | Refills air mid-dive, offered when air runs out       |

## Why it's set up this way

- Free players can finish the whole game: every world, the stations up to x16, daily
  rewards, codes and the aquarium upgrades cost nothing. Robux only makes things faster.
- Cash packs grow with the player, so they stay worth buying in the late worlds.
- The Starter Pack shows as a "ONE TIME!" card on screen for new players.
- The prices are starting suggestions in the usual range for this kind of game, not
  measured data. Change them on the Roblox website any time; no code change is needed.
- Test purchases in Studio are free (Studio fakes them), so try each one before launch.
