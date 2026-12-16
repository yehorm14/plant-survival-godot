# Plant

A 2D strategy game built in Godot 4.5: plant crops and defenders, then keep at least one alive for five minutes while weather events hit the map.

**[Play in browser](https://yehorm14.github.io/plant-survival-godot/)** (Web build, deployed from `main` by GitHub Actions).

![15 seconds of play: planting crops and defenders, then a tornado crosses the map](docs/images/gameplay.gif)

![Gameplay with a plant info panel during a tornado event](docs/images/gameplay.png)

## Why it is useful

- A finished, playable Godot project with a full loop: menu, play, win or lose.
- The Web build runs in a browser from a static host with no install.

## Features

- 10 plants: six producers (sunflower, tomato, potato, carrot, corn, bamboo) and four defenders (white pine, cactus, tropical tree, sakura).
- Plants grow in stages only with enough water tiles nearby and shrink without it.
- Five random events: volcano, flooding, tornado, meteorite, storm. They get more frequent over time.
- A harvest every 5 seconds gives a random seed and score. Each fully grown bamboo adds one extra bamboo seed per harvest (it does not add score).
- Plants heal slowly while they have at least 100% water nearby: about 0.3 hp per drink tick (every 10 seconds) per 100% of water, up to their starting health. All plants heal the same way.
- Any plant hit by a wind gust absorbs its damage, up to its own health, and only the rest carries on. So high-health defenders (white pine, tropical tree, cactus) shield the plants behind them from gusts. Tornadoes themselves are not blocked. Each sakura also adds 10 score to every harvest.
- Hover over a plant or seed to see its stats and water level.
- Placement hint shows the water level of a tile before you plant.

## How to play

- Press **PLAY!**. The game starts when you place your first seed.
- Click a seed slot, then hold the left mouse button on a grass tile to plant. Esc cancels.
- Producers raise your score. Defenders protect your other plants.
- Survive the 5-minute timer with a living plant to win. You lose when all plants die.

## How it works

- `scenes/game_state.gd`: inventory, placement, hover info, end screen.
- `scenes/game_loop.gd`: timer, harvests and random events.
- `plants/`: a `Plant` base class, with `ProducerPlant` and `DefenderPlant` subclasses that set the stats per plant.
- `entities/`: weather objects such as the tornado and wind gust.

## Tech stack

- Engine: Godot 4.5, GDScript, Compatibility renderer
- Export: Godot Web template (single-threaded) and Windows, macOS and Linux desktop presets
- Tooling: GitHub Actions builds the Web export and deploys it to GitHub Pages

## Download

Desktop builds for Windows, macOS and Linux are attached to the repository's [Releases](../../releases) page. A release appears once a version tag (`v*`, for example `v1.0.0`) is pushed: `.github/workflows/release.yml` then exports the three builds and attaches one zip per platform. Until the first `v*` tag is pushed there are no releases to download.

Notes: the builds are not code-signed. On macOS right-click the app and choose **Open** the first time; on Linux run `chmod +x plant.x86_64`.

## Run locally

Open the folder in Godot 4.5 and press Play. For the Web build (needs the 4.5 export templates):

```
mkdir -p build/web && godot --headless --export-release "Web" build/web/index.html
cd build/web && python3 -m http.server 8000
```

## Deploying to GitHub Pages

`.github/workflows/pages.yml` builds the Web export on every push and pull request, and deploys it from `main` (push, or **Actions > Build and deploy web export > Run workflow** on `main`). Pull requests only build.

The repository's Pages source is set to **GitHub Actions** (Settings > Pages > Build and deployment). If it is ever switched back to "Deploy from a branch", the deploy job fails with `Failed to create deployment (status: 404)` even though the build passes. The game is served at https://yehorm14.github.io/plant-survival-godot/.

## CI security

- Workflows default to a read-only `GITHUB_TOKEN` (`permissions: contents: read`). Only the Pages deploy job gets `pages: write` and `id-token: write`, and only the release job gets `contents: write`.
- Every action is pinned to a full commit SHA, with the version in a comment. `.github/dependabot.yml` opens a weekly PR to update them.
- The Godot editor and export templates are checked against the SHA-512 sums from the Godot release before use. Update `GODOT_*_SHA512` together with `GODOT_VERSION`.

## Tests

CI imports the project, builds the Web export and runs the headless gameplay tests in `tests/`. `tests/smoke_test.gd` plays the real game scene with a 3-second timer and a fixed RNG seed: placing the first seed starts the run, harvests add seeds, and `game_over` fires exactly once for a win and for a loss. It needs no window and no network. Locally, with Godot 4.5 on your `PATH`:

```
tests/run_tests.sh                     # runs every tests/*_test.gd
godot --headless --path . --script res://tests/smoke_test.gd   # just the smoke test
```

Each test exits with status 1 if a check fails. On a fresh clone run `godot --headless --import` once first (`run_tests.sh` does it for you).

`tests/bamboo_harvest_test.gd` checks that harvesting bamboo grants an extra bamboo seed, as its tooltip says; it runs as part of `tests/run_tests.sh` too.

`tests/producer_maturity_test.gd` checks that a producer's `plant_finished_growing` signal fires once when it reaches its final stage, not every frame after, and once more if it shrinks in a drought and grows back.

`tests/last_plant_loss_test.gd` checks that losing the last plant ends the round as a loss at once, so a seed placed on the same frame cannot turn it into a win.

`tests/plant_descriptions_test.gd` checks that each plant's tooltip numbers match its script, and covers healing, gust blocking by defenders and the sakura harvest bonus.

`tests/menu_layout_test.gd` checks that the main menu keeps its art at 4:3 and that the buttons stay clear of the title at 390x844, rotated, and 1280x800.

## Team and my role

Built at the GUTS hackathon (October 2025). Original team repository: [Aunarky/hackathon-2025](https://github.com/Aunarky/hackathon-2025).

- Aunarky: main scene, inventory and placement.
- kailo9: plant classes, difficulty, timers, tutorial.
- 3kate90 (Kate Mykytenko): art, effects, main menu.
- yehorm14 (Yehor Mykhailov, me): plant balancing and plant descriptions.

## Licence

No licence chosen. All rights reserved by the authors.
