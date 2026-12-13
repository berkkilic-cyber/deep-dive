# Models to grab from the Creator Store

The game already works with simple built-in placeholder shapes. Every model you add makes it
look better, one at a time, in any order. Start with the Lake (it's what new players see first).

Store: https://create.roblox.com/store/category/3d (choose **Models**)

## How to add a model (2 minutes each)

1. Search the store for the words in the table below.
2. Pick one. Before clicking Get, check it's safe (see the safety list below).
3. Click **Get**, signed in with the **same Roblox account that owns the game**.
   (The game can only load models that account owns.)
4. Copy the number from the page address:
   `create.roblox.com/store/asset/`**`1234567890`**`/...`
5. Open `src/shared/Assets.luau`, find the name in the left column below, and replace its `0`
   with that number. Save. Press Play in Studio.

Don't worry about size or which way it faces: creatures and treasure are resized for you,
and scenery is scaled to a sensible size (`Assets.SceneryLength`).

**Other way:** drag the model from the Toolbox into **ServerStorage**, put it in a Folder
named `Models`, and rename the model to the name in the left column (for example `Shark`).
Save the place file. Models there win over IDs.

## A model swims sideways or backwards?

Open `src/shared/Assets.luau`, find `Assets.Turn` near the top and add a line with the
creature's name and how many degrees to spin it, for example `Orca = 90,` (try 90, 180 or -90).

## Safety: free models can hide scripts

Some free models carry scripts that spam, lag, or hand control of your game to someone else.

- The game **deletes every script** inside models it loads (and warns in the Output window
  when it does), so a hidden script can't run through this loader.
- Still prefer models with **no scripts** (the store page lists what's inside) and from
  **verified creators** (blue check mark).
- Never drag a free model straight into Workspace in your real game without looking inside it
  first. If you see a Script, LocalScript or ModuleScript you didn't expect, delete it.
- Avoid models whose names include things like "admin", "loader", "require" or "virus fix".
- Prefer models with few parts (under ~500): big ones slow down phones.

## The list

### Lake (start here)
| Name in Assets.luau | Search for |
|---|---|
| `Frog` | frog |
| `Carp` | carp fish / koi |
| `Catfish` | catfish |
| `Pike` | pike fish |
| `OldBoot` | old boot |
| `LostCoin` | gold coin |
| `FishingLure` | fishing lure |
| `SilverRing` | ring |
| `GoldWatch` | pocket watch |
| `Reeds` | reeds / cattails |
| `Pier` | wooden dock / pier |
| `Rock` | rock |

### River
| Name | Search for |
|---|---|
| `Trout` | trout |
| `Crayfish` | crayfish / lobster (set: Lobster 13601736490) |
| `Salmon` | salmon |
| `Sturgeon` | sturgeon |
| `Crocodile` | crocodile, rare (set: 9944877977) |
| `RiverStone` | gemstone / crystal |
| `GoldFlake`, `GoldNugget` | gold nugget |
| `OldLantern` | lantern |
| `GoldPan` | gold pan |
| `Waterfall` | waterfall |

### Sea
| Name | Search for |
|---|---|
| `Clownfish` | clownfish |
| `Crab` | crab (set: 5357291777) |
| `Seahorse` | seahorse (set: 2642242925) |
| `SeaTurtle` | sea turtle (set: 107316882966610) |
| `Lobster` | lobster, rare (set: HD lobster mesh 705226878) |
| `Starfish` | starfish (set: 103398283852541) |
| `Pearl` | pearl / clam |
| `NoteBottle` | message in a bottle |
| `CoralGem` | gem |
| `Compass` | compass |
| `Coral` | coral |

### Ocean
| Name | Search for |
|---|---|
| `Tuna` | tuna |
| `Octopus` | octopus |
| `Swordfish` | swordfish |
| `Shark` | shark |
| `WhaleShark` | whale shark, rare (set: 15805726600) |
| `Orca` | orca, rare (set: 5363603391) |
| `BlueWhale` | blue whale, rare (set: 13676783065) |
| `Doubloon` | pirate coin |
| `ShipBell` | ship bell |
| `Spyglass` | spyglass / telescope |
| `PirateChest` | treasure chest |
| `GoldAnchor` | anchor |
| `Kelp` | kelp / seaweed |
| `Shipwreck` | shipwreck / sunken ship |

### Deep Ocean
| Name | Search for |
|---|---|
| `Jellyfish` | jellyfish |
| `Anglerfish` | anglerfish (set: 5439350551) |
| `GulperEel` | eel |
| `GiantSquid` | giant squid |
| `SpermWhale` | sperm whale, rare (set: 5228070761) |
| `GlowCrystal`, `CrystalCluster` | crystal |
| `DeepPearl`, `AbyssOrb` | orb / pearl |
| `SubPart` | submarine |
| `GlowPlant` | glowing plant / mushroom |

### Abyss
| Name | Search for |
|---|---|
| `LavaEel` | eel (a red one looks great) |
| `FireCrab` | crab (set: Devilish crab 128214626325185) |
| `MagmaRay` | manta ray / stingray |
| `SeaDragon` | sea dragon / sea serpent |
| `Obsidian`, `MagmaGem`, `VolcanoHeart` | lava crystal / gem |
| `FireOpal` | opal / gem |
| `DragonScale` | dragon scale |
| `LavaRock` | lava rock / volcanic rock |

### Lost City
| Name | Search for |
|---|---|
| `GoldenSeahorse` | seahorse |
| `TempleFish` | tropical fish |
| `Leviathan` | leviathan / sea monster |
| `Kraken` | kraken |
| `MermaidRelic` | mermaid / shell |
| `GoldenStatue` | gold statue |
| `Trident` | trident |
| `RoyalCrown` | crown |
| `AtlantisOrb` | magic orb |
| `TempleRuin` | temple ruins / greek temple |
| `Statue` | statue |

### Hub, trainers and player gear
| Name | Search for |
|---|---|
| `PalmTree` | palm tree |
| `FishTank` | not used any more: every plot always gets the built-in glass tank |
| `Bucket` | bucket |
| `Bathtub` | bathtub |
| `SwimmingPool` | swimming pool |
| `ScubaTank` | scuba tank / oxygen tank |
| `Harpoon` | harpoon / spear gun |

Tip: Roblox's own Terrain water already makes the lakes, rivers and oceans, so you don't need
any water models.
