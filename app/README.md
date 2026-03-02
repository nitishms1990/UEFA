# Flutter Client

Flutter frontend that will consume the prediction market backend.

## Structure

```
app/
├── pubspec.yaml
└── lib/
    ├── models/
    │   └── prediction_market.dart
    └── services/
        └── market_service.dart
```

## Next Steps
1. Add UI screens that render `PredictionMarket` instances.
2. Wire `MarketService` into state management (Provider, Bloc, Riverpod, etc.).
3. Replace the placeholder API URL with the deployed backend endpoint.
