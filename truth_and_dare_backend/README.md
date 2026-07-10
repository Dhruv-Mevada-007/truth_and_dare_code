# Truth & Dare — Django Backend

REST API for the Truth & Dare game: game sessions, players, a categorized
Truth/Dare question bank, and a secure server-side proxy to the Mistral AI
API (the API key never touches the Flutter app).

## Setup

```bash
cd truth_dare_backend
pip install -r requirements.txt
```

Copy the env template and fill in your Mistral key when you have it:

```bash
cp .env.example .env
# then edit .env and set MISTRAL_API_KEY=...
```

Until you add a real key, the `/api/ai/suggest/` endpoint will respond with
a clean `503 { "code": "not_configured" }` — the Flutter app already
handles this and falls back to the static question library.

## Run

```bash
python manage.py migrate
python manage.py seed_questions   # populates ~80 categorized truths/dares
python manage.py runserver 0.0.0.0:8000
```

The API is now at `http://localhost:8000/api/`.

Optional: create an admin user to browse/edit data at `/admin/`:

```bash
python manage.py createsuperuser
```

## Key endpoints

| Method | Path | Purpose |
|---|---|---|
| POST | `/api/sessions/` | Create a session with mode + nested players |
| GET | `/api/sessions/<id>/` | Fetch a session and its players |
| POST | `/api/sessions/<id>/spin/` | Spin the bottle — picks target (+ asker if one_to_one) |
| GET | `/api/sessions/<id>/turns/` | Recent turn history for a session |
| GET | `/api/players/?session=<id>` | List players in a session |
| GET | `/api/questions/?type=truth&category=funny` | Browse the static question bank |
| GET | `/api/questions/random_pick/?category=funny` | One random truth + dare |
| POST | `/api/ai/suggest/` | Mistral-generated truths/dares for the current turn |

### `POST /api/ai/suggest/` body

```json
{
  "session": "<uuid>",
  "target_player": "<uuid>",
  "asker_player": "<uuid optional, one_to_one mode>",
  "category": "funny (optional)",
  "turn_log": "<uuid optional, attaches result to that turn's history>"
}
```

Responses:
- `200` → `{ "truths": [...], "dares": [...] }`
- `503` `{ "code": "not_configured" }` → no Mistral key set yet
- `502` `{ "code": "request_failed" }` → Mistral call failed (rate limit, network, bad response)

## Adding your Mistral API key later

1. Get a key from https://console.mistral.ai/
2. Open `.env` and set `MISTRAL_API_KEY=your_real_key`
3. Restart the server — no code changes needed.

## Connecting the Flutter app

By default the Flutter app points at:
- `http://10.0.2.2:8000/api` on the Android emulator
- `http://localhost:8000/api` everywhere else (iOS simulator, web, desktop)

For a physical phone on the same Wi-Fi, change `ApiService.baseUrl` in
`lib/services/api_service.dart` to your machine's LAN IP, e.g.
`http://192.168.1.50:8000/api`, and make sure `runserver` binds to
`0.0.0.0` (already shown above) so it's reachable from other devices.

## Notes on the question bank

`game/management/commands/seed_questions.py` seeds ~80 questions across 8
categories (funny, deep, spicy, friendship, embarrassing, party, couples,
random) for both Truth and Dare. Edit that file and re-run
`python manage.py seed_questions` to add more — it's idempotent
(`get_or_create`), so re-running won't duplicate existing entries. You can
also add/edit questions directly in the Django admin at `/admin/`.
