# QuestPin

Turn real-life errands into game missions. Write a mission ("The Caffeine Heist: grab two iced lattes"), drop it on a real place on the map, and text it to someone. They accept it, follow the route on a game-style map, and the moment their phone reaches the spot the app pays out the reward with a full-screen "job done" banner. Timed missions count down and fail if the clock runs out.

Built with Swift, SwiftUI, MapKit and CoreLocation. No accounts, no servers, no API keys: place search and directions come from Apple Maps, and missions travel as links.

## What it does

- **Live game map** of where you are, with your position, mission markers, the route and a target circle.
- **Create missions** with a title, objective, difficulty, reward, optional time limit and how close counts as "arrived". Pick the spot by searching Apple Maps or tapping the map.
- **Random mission** button: picks a mission idea (coffee run, supply run, gym trial…) and drops it on a real nearby place of that kind.
- **Send missions** through the share sheet (Messages, WhatsApp, anything). The message holds a `questpin://` link that opens the mission in the app, plus an Apple Maps link for anyone without it.
- **Receive missions**: tap the link, or paste the message on the Paste screen, then accept and start or save for later.
- **Mission tracker HUD**: distance, walking or driving time, an arrow that points at the target, and a countdown for timed missions.
- **Automatic completion** when you get within range (with GPS-noise tolerance), a speed bonus of up to +50% for beating a timer with time to spare, and failure when time runs out.
- **Stats**: total earned, missions passed and failed, current and best streak. Everything is saved on the phone.

## Map styles

Eight original themes, each going for the feel of a kind of game. They change the map type, color grade, HUD colors and font style, marker shapes, screen effects, reward currency and the win/lose banners. No names, logos, fonts or art from any existing game are used.

| Theme | Going for | Look |
| --- | --- | --- |
| Sunset Syndicate | Open-world crime | Dark 3D city, pink-and-teal neon sunset, condensed type, "$" rewards |
| Extraction Ops | Extraction shooter | Desaturated satellite view, hazard orange, tactical grid, film grain, shrinking extraction zone |
| Block World | Blocky sandbox | Bright 3D city with all points of interest, chunky rounded panels, coins |
| Storm Circle | Battle royale | Bright flat map, purple storm circle that closes in on the target as the timer runs |
| Ember Realm | Fantasy RPG | Sepia parchment map, serif type, gold, vignette |
| 8-Bit Quest | Retro arcade | Green phosphor tint, scanlines, square markers, monospaced type |
| Orbital HUD | Sci-fi shooter | Satellite view in cyan, scanlines, grid, "objective secured" |
| Dust Runner | Post-apocalyptic | Rust-tinted 3D satellite view, heavy grain, scrap, a closing zone |

Pick one from the palette button at the top right. The map changes behind the picker as you tap.

## Run it on your iPhone

You need a Mac with **Xcode 15 or newer** and an iPhone on **iOS 17 or newer**. A free Apple ID is enough.

1. Clone the repo and open the project:
   ```bash
   git clone https://github.com/dannysusername/Sidequest.git
   cd Sidequest
   open QuestPin.xcodeproj
   ```
2. In Xcode, click the **QuestPin** project in the left sidebar, select the **QuestPin** target, and open **Signing & Capabilities**.
3. Check **Automatically manage signing**, and under **Team** pick your Apple ID (Xcode > Settings > Accounts > + to add one if it isn't there).
4. If Xcode says the bundle identifier isn't available, change **Bundle Identifier** to something unique, like `com.yourname.questpin`.
5. Plug in your iPhone, unlock it, and tap **Trust** if asked. Choose it as the run destination at the top of the Xcode window.
6. On the iPhone, turn on **Settings > Privacy & Security > Developer Mode** if iOS asks for it (it restarts the phone).
7. Press **Run** (⌘R). The first time, iOS may block the app: go to **Settings > General > VPN & Device Management**, tap your Apple ID and tap **Trust**, then run again.
8. Allow location access when the app asks.

Apps signed with a free Apple ID stop opening after 7 days. Press Run in Xcode again to refresh it.

To try it without a phone, pick an iPhone simulator in Xcode and use **Features > Location** (or the location arrow in the debug bar) to fake where you are.

## Tests

Unit tests cover the distance and bearing math, the mission rules (arrival, GPS tolerance, timers, the shrinking zone, the speed bonus), the share-link encoding and its hostile-input checks, and saving and loading. Run them in Xcode with ⌘U, or:

```bash
xcodebuild test -project QuestPin.xcodeproj -scheme QuestPin -destination 'platform=iOS Simulator,name=iPhone 16'
```

GitHub Actions runs the same tests and an unsigned device build on every push (`.github/workflows/ios.yml`).

## How it's put together

```
QuestPin/
  App/QuestPinApp.swift        app entry, creates the store and location manager
  Models/                      pure Swift, no UI: missions, geometry, rules, share links, themes, mission ideas
  Store/MissionStore.swift     the list of missions and stats, saved as JSON in Application Support
  Services/                    CoreLocation wrapper, Apple Maps search and directions
  Theme/                       per-theme map style, colors, fonts and screen effects
  Views/                       map screen, HUD, mission card, create form, lists, pickers
QuestPinTests/                 XCTest unit tests
scripts/gen_xcodeproj.py       regenerates QuestPin.xcodeproj after adding or moving files
```

The rules live in `MissionEngine` and take the location and time as inputs, so they're tested without a phone. The share link is `questpin://mission?d=` followed by a small base64url JSON payload; received links are checked and clamped (coordinates, radius, reward, time limit, text length) before they become a mission.

If you add new Swift files outside Xcode, run `python3 scripts/gen_xcodeproj.py` to add them to the project, or just drag them into Xcode.

## Screenshots

Coming soon.

## Ideas for later

- Background arrival alerts with region monitoring
- Multi-stop missions (checkpoints in order)
- Leaderboard between friends
