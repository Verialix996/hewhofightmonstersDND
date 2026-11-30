# HWFWM Sheet

An iPhone character sheet for a custom tabletop game based on *He Who Fights With Monsters*.

## Features
- **6 attributes** (STR, DEX, CON, INT, WIS, CHA). Each one has:
  - a die you pick (d8, d10, d12 or d20)
  - a score, which gives the D&D modifier `floor((score - 10) / 2)`
- **3 essences + 1 confluence.** Each is linked to one attribute and has **5 editable abilities**. An ability has:
  - a name and a description
  - optional effect dice (e.g. `2d6+1`)
  - a **Heals** flag
- **Rolling:**
  - Exploding dice: a max roll is rolled again and added.
  - Every roll adds the linked attribute's modifier.
  - You can roll against a DC. If the die's average plus the modifier meets the DC, it's an **automatic pass**.
- **5 HP:**
  - **Damage check:** failing costs 1 HP for regular damage, or 2 HP for ability damage.
  - **In combat:** only abilities marked *Heals* can restore HP. You can heal any character.
  - **Out of combat:** a **recovery check** gives +1 HP per pass against the GM's DC. You keep rolling until you fail or reach full HP.
- **Saving and characters:** multiple characters, saved automatically on the phone.

## How it gets built (no Mac needed)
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
project.yml                 XcodeGen spec
HWFWMSheet/Model            Attribute, Die/Stat/DiceExpression, characters, RollEngine (all rules)
HWFWMSheet/Store            JSON persistence
HWFWMSheet/Views            SwiftUI screens
HWFWMSheetTests             Unit tests for dice, rules and persistence
.github/workflows           CI build
```
All game rules are in `HWFWMSheet/Model/RollEngine.swift`. For example, auto-pass is decided by `isAutoPass`.
