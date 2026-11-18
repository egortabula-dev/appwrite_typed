# orders_app

Internal app for managers: the unpaid orders of a customer, marking an order
paid, cancelling and deleting orders.

Backend: Appwrite 2.7 (self-hosted), database `main`, tables `orders` and
`customers`. An order points to its customer through the `customer`
relationship column.

## Layout

| Path | What |
|---|---|
| `lib/` | the app: bootstrap, cubits, pages |
| `packages/orders_api_client` | data layer: talks to Appwrite `TablesDB` |
| `packages/orders_repository` | domain layer: models and failures for the UI |

## Commands

```bash
flutter pub get
flutter analyze
flutter test
(cd packages/orders_api_client && flutter test)
(cd packages/orders_repository && flutter test)
```

`schema.snapshot.json` in the root is the schema of the tables as pulled from
the server.
