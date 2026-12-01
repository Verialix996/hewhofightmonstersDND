# HWFWM Sheet

An iPhone character sheet for a custom tabletop game based on *He Who Fights With Monsters*.

It comes in two versions with the same rules:
- **Web app** (`web/`): runs in any browser, can be hosted anywhere, and works offline. See [Web version](#web-version).
- **iOS app** (`HWFWMSheet/`): a native SwiftUI app, installed with SideStore.

## Features
- **4 attributes**: Power (PWR), Speed (SPD), Spirit (SPI) and Recovery (REC). Each one is just a die you pick (d8, d10, d12 or d20). There are no scores or modifiers.
- **3 essences + 1 confluence.** Each is linked to one attribute and has **5 editable abilities**. An ability has:
  - a name and a description
  - optional effect dice (e.g. `2d6+1`)
  - a **Heals** flag
- **Rolling:**
  - Exploding dice: a max roll is rolled again and added.
  - Ability and essence rolls use the linked attribute's die.
  - You can roll against a DC. If the die's average meets the DC, it's an **automatic pass**.
- **5 HP:**
  - **Damage check:** failing costs 1 HP for regular damage, or 2 HP for ability damage.
  - **In combat:** only abilities marked *Heals* can restore HP. You can heal any character.
  - **Out of combat:** a **recovery check** gives +1 HP per pass against the GM's DC. You keep rolling until you fail or reach full HP.
- **Edit mode:** a character sheet opens read-only. Tap **Edit** (top right) to change the name, rank, notes, stat dice and essences, then **Done**. Rolling and HP work in both modes.
- **Saving and characters:** multiple characters, saved automatically on the phone.

## Web version
A static site (plain HTML, CSS and JavaScript). There's no build step and nothing to install.

**Where your data is stored:** only in the browser, in `localStorage` on that device. Nothing is sent to a server, so the host only serves the files. Each browser and device has its own characters. To move characters between devices, use **Export** and then **Import** on the character list. Exported files use the same JSON format as the iOS app's `characters.json`, so you can import characters from the iPhone app too.

> On iPhone, Safari may delete a website's data if you don't open it for about 7 days. Add the page to your Home Screen (Share → *Add to Home Screen*), which exempts it, and export a backup now and then.

**Run it locally:**
```bash
cd web && python3 -m http.server 8000
# open http://localhost:8000
```
Opening `index.html` directly as a file doesn't work, because browsers block JavaScript modules on `file://`.

**Test the rules:** `node --test "web/tests/*.test.mjs"`

**Host it on GitHub Pages:**
1. Go to the repo's *Settings → Pages* and set *Source* to **GitHub Actions**. On a free account, Pages requires a public repo.
2. Push to `main`. The *Web app* workflow runs the tests and then publishes `web/` to `https://<you>.github.io/<repo>/`.

Any other static host also works (Netlify, Cloudflare Pages, or your own server). Upload the contents of `web/` except `tests/`.

**Updating:** when online, the app always loads the newest files. The offline copy updates automatically. If you add or rename a file, add it to the list in `web/sw.js` and bump `VERSION` there.

## How the iOS app gets built (no Mac needed)
There is no Xcode project in the repo.
1. On every push, GitHub Actions (macOS) runs **XcodeGen** to create the project from `project.yml`.
2. It runs the unit tests.
3. It builds an **unsigned** `HWFWMSheet.ipa`.

Where to get the `.ipa`:
- **From any branch:** it's under *Actions → the run → Artifacts*. That download is a zip with the `.ipa` inside.
- **From `main`:** it's also published as the **`latest` release**. On a public repo you can download it straight from Safari on the iPhone.

## First-time setup
1. Create a GitHub repo and push this folder:
   ```bash
   git init && git add . && git commit -m "Initial app"
   git branch -M main
   git remote add origin https://github.com/<you>/<repo>.git
   git push -u origin main
   ```
2. Install **SideStore** on your iPhone with your (free) Apple ID. Follow the official guide at https://sidestore.io. The Linux setup uses their `iloader` tool.
3. On the iPhone, download `HWFWMSheet.ipa` from the latest release (or from the Actions artifact). Open it with SideStore and install.

## The 7-day limit
Apps signed with a free Apple ID expire after 7 days. To keep the app working, open SideStore and tap **Refresh All** at least once a week. Your character data is kept when you refresh.

A paid Apple Developer account ($99/yr) removes this limit and allows TestFlight.

## Updating the app
1. Push changes.
2. Wait for the green build.
3. Download the new `.ipa`.
4. Install it over the old one in SideStore. Your data is kept.

## Project layout
```
web/                        Web app: js/rules.js (all rules), js/store.js (localStorage), js/app.js (UI)
web/tests                   Node tests for the web rules
project.yml                 XcodeGen spec
HWFWMSheet/Model            Attribute, Die/Stat/DiceExpression, characters, RollEngine (all rules)
HWFWMSheet/Store            JSON persistence
HWFWMSheet/Views            SwiftUI screens
HWFWMSheetTests             Unit tests for dice, rules and persistence
.github/workflows           CI: build-ipa.yml (iOS), web.yml (web tests + GitHub Pages)
```
All game rules are in `HWFWMSheet/Model/RollEngine.swift`. For example, auto-pass is decided by `isAutoPass`.
