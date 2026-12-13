# Deep Dive: launch notes (keep in mind for every change)

Notes from Berk on how Roblox tests a new game and how to market it. Source for the
discovery facts: https://create.roblox.com/docs/discovery

## How Roblox's test works

- Roblox shows a new game to a small group first. If that group plays and pays well, it
  shows the game to more groups like it.
- What it grades: how often people who see the game press play, how many leave in the first
  minutes, how many come back (day 1, days 2 to 7, days 8 to 28), and playtime per player.
- Only players who found the game by themselves count for the ranking. Players from ads,
  friends, search or social media don't count there, but they help the game get considered.
- It is relative: if other games hold players better, our reach can drop even when our own
  numbers stay the same.

## What that means for the build

1. The first five minutes matter most. First catch and first upgrade inside a minute or two.
2. There must always be a clear next goal on screen.
3. There must be a reason to come back tomorrow (daily rewards, offline earnings, streaks).
4. Icon, thumbnails and title are the ad: they decide whether people press play.

## Marketing checklist

1. Polish onboarding before spending on traffic.
2. Test several icons and thumbnails, keep the winners.
3. Seed first players with a small Sponsored ads budget, to gather data rather than scale.
4. Short gameplay clips on TikTok and YouTube Shorts, Roblox YouTubers in the genre, a
   Discord server and a Roblox group for update days.
5. Update on a steady rhythm: each update is a fresh chance to be re-tested.
6. Watch Creator Hub > Analytics > Acquisition > Home Recommendations to see which
   signal is holding the game back.

## First-session timings we are aiming for

Worked out on paper from the numbers in the code. Not yet measured with real players.

| Moment | Target | Why it should land there |
|---|---|---|
| First Lungs | 5 s | The free x1 station is about 30 studs from the spawn |
| Tutorial training step done | 10 s | 5 Lungs at 1 per second |
| In the Lake water | 25 to 30 s | Lake portal is the closest portal; the dock is right at the arrival point |
| First treasure and first catch | 30 to 40 s | 45% of a dive's loot appears within 45 studs of where you jump in, 75% within the depth you can reach; your first 3 dives put 4 easy fish (1 or 2 taps) right beside your path down, later dives 2 |
| First cash | 40 to 45 s | Treasure pays the moment you surface |
| First deposit in the aquarium | about 55 s | GO TO BASE lands a short walk in front of your own tank |
| First upgrade (Snorkel, $300) | 1 to 1.5 min | One dive's treasure covers it |
| First rebirth (1,000 Lungs) | 6 to 10 min | 1 train per second (16 min if you only stand there with no gear); the Bathtub trainer ($2K) triples it and clicked bubbles roughly double it |
| Later rebirths | 10 to 20 min each | Lung limits grow about 2.5x per rebirth; better stations, trainers and bubbles keep pace |

After the tutorial a "NEXT:" line under the Lungs bar always shows the next goal.

## Store art

Draft icon and thumbnails are in `art/` (icon-512.png, thumbnail-1.png, thumbnail-2.png),
drawn by `art/make_art.py`. Upload them in Creator Hub > your game > Configure > Icon / Thumbnails.

## Still weak

- Nothing has been playtested with real new players, so the timings above are a plan.
- The store art is simple drawn art, not screenshots of the real game. Replace or test
  against in-game screenshots once the game looks final.
