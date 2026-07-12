# Truth & Dare — Flutter App

A dark-themed, party-night Truth & Dare game: add players, spin the bottle,
get picked, choose Truth or Dare, and get fresh AI-generated suggestions
from Mistral (proxied securely through the Django backend) alongside a
browsable static question library.

## ⚠️ Important — generate the native platform folders first

This project was scaffolded as Dart source only (`lib/`, `pubspec.yaml`)
without running `flutter create`, since that requires the Flutter SDK and
a connected toolchain to generate correctly for your exact installed
version. Before running the app, do this once:

```bash
cd truth_dare_app
flutter create . --org com.yourname --project-name truth_dare_app
```

This generates `android/`, `ios/`, `web/`, etc. **without** touching your
existing `lib/` or `pubspec.yaml` (it only fills in missing platform
folders). Then:

```bash
flutter pub get
```

## Run

Make sure the Django backend is running first (see its README), then:

```bash
flutter run
```

### Pointing the app at your backend

Open `lib/services/api_service.dart` and check `_defaultBaseUrl()`:

- **Android emulator** → already defaults to `http://10.0.2.2:8000/api`
  (emulator's alias for your machine's `localhost`)
- **iOS simulator / web / desktop** → already defaults to
  `http://localhost:8000/api`
- **Physical device** → change it to your computer's LAN IP, e.g.
  `http://192.168.1.50:8000/api` (find it with `ipconfig` / `ifconfig`),
  and make sure your phone is on the same Wi-Fi network.

## How the game flows

1. **Home** → Start New Game or Browse Question Library
2. **Setup** → pick Group or One-to-One mode, add players (name + icon +
   color), then Start Game
3. **Game screen** → players sit in a circle around a spinning bottle;
   tap "Spin the Bottle"
4. The backend randomly picks a target player (and, in One-to-One mode, a
   random distinct asker)
5. **Turn result screen** → reveals who was picked, lets them choose
   Truth or Dare, and immediately fetches AI suggestions for that choice
6. If Mistral isn't configured yet, the screen shows a clear notice and
   points to the Question Library instead — the game never stalls
7. **Question Library** → browse all static questions by Truth/Dare and
   category, any time, even mid-game (via the book icon in the app bar)

## Project structure

```
lib/
  models/         Player, GameSession, Question, AI suggestion data classes
  services/       ApiService (talks to Django), typed exceptions
  providers/      GameProvider — all game state lives here
  theme/          Colors, typography, ThemeData (dark, violet/amber palette)
  widgets/        SpinningBottle, PlayerCircleLayout, PlayerAvatar, etc.
  screens/        Home, Setup, Game, TurnResult, QuestionLibrary
```

## Design notes

- **Truth** energy = violet → magenta gradient (introspective, cool)
- **Dare** energy = amber → red gradient (bold, hot)
- The spinning bottle is the signature visual: a hand-painted glass shape
  (via `CustomPainter`) with a rotating ambient glow, landing precisely on
  whichever player the backend picked.
- Everything is dark-mode only by design — there's no light theme toggle,
  since this is meant to feel like a party-night app, not a productivity
  tool.

## Adding the Mistral key later

You don't need to touch the Flutter app at all — the key lives only in
the Django backend's `.env` file. Once it's set there and the server is
restarted, AI suggestions will start working automatically; no app
rebuild needed.
