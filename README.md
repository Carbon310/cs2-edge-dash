# CS2 HUD Widget helper

Companion helper for the **CS2 HUD Widget** widget for the Corsair Xeneon Edge (iCUE).

Counter-Strike 2 can send live match data (health, weapons, score, money, bomb state) to a program on your PC. iCUE widgets cannot receive that data directly, so this small helper catches it and hands it to the widget. Nothing leaves your PC: the helper only listens on `127.0.0.1` (this computer), port `3210`.

## Requirements

- Windows PC with Counter-Strike 2 (Steam)
- Corsair iCUE 5.x with a Xeneon Edge
- The CS2 HUD Widget widget

## Setup

1. [Download CS2-Edge-Helper.zip](https://github.com/Carbon310/cs2-edge-dash/raw/main/downloads/CS2-Edge-Helper.zip) and unzip it anywhere.
2. Double-click **Start CS2 Edge Helper.bat**. A small window opens. Leave it open while you play.
   It tries to copy `gamestate_integration_cs2edge.cfg` into Counter-Strike 2 for you. If it says it could not find the game, copy that file by hand into
   `...\steamapps\common\Counter-Strike Global Offensive\game\csgo\cfg`.
3. Restart Counter-Strike 2 once after the config is in place.
4. In iCUE, add the **CS2 HUD Widget** widget. When iCUE asks to let it reach `127.0.0.1` port `3210`, allow it (iCUE Settings, Widget Access).
5. Add the widget once for each block you want (Status, Loadout, Score, Money, Objective, Stats) and pick the block in its settings.

## Troubleshooting

- Block says **HELPER NOT RUNNING**: start the helper (step 2).
- Block says **WAITING FOR MATCH**: you are in the menu; start or join a match.
- Nothing updates in a match: restart CS2 once after the config file is installed.

## Privacy

The helper listens on this computer only and sends nothing to the internet. It is a single PowerShell script you can read: `helper/CS2 Edge Helper.ps1`.

## Files

- `helper/CS2 Edge Helper.ps1`: the helper
- `helper/Start CS2 Edge Helper.bat`: launcher
- `helper/gamestate_integration_cs2edge.cfg`: the CS2 game state config
