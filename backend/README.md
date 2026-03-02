# Backend Service

Node.js + TypeScript service that exposes prediction market data via an API.

## Structure

```
backend/
├── package.json        # Node + TypeScript metadata
├── tsconfig.json       # TypeScript compiler options
└── src/
    └── models/
        └── predictionMarket.ts  # Domain interface shared across layers
```

## Next Steps
1. Implement express (or preferred framework) server handlers that return `PredictionMarket` payloads.
2. Add persistence (PostgreSQL, Firestore, etc.) and data access layer.
3. Wire up validation/tests around market lifecycle events.

## External Data (API-Football)

- Set `RAPIDAPI_KEY` in your environment so the `FootballApiService` can authenticate requests.
- `getUCLFixtures()` currently fetches fixtures between **2026-02-24** and **2026-02-25** for league ID `2` (UEFA Champions League) and maps them into `PredictionMarket` objects.
- Install dependencies before running any scripts:
  ```bash
  npm install
  ```
