# Flutter Local-First Cart

A Flutter shopping cart built around one engineering problem: **the cart belongs to the
device, the catalog belongs to the server, and the two disagree.** Cart operations are
local, immediate, and persisted; the server is consulted at checkout, and the resulting
differences are reconciled explicitly instead of being silently overwritten.

Not an offline-first application. Products are fetched from a (mock) backend and a
connection is required to validate or place an order. What is local-first is the **cart**:
adding, removing, and changing quantities never waits on the network, and the cart is
still there after a restart.

---

## Overview

Most cart implementations treat the server as the owner of cart state: every quantity tap
is a request, the spinner is the UI, and a dropped connection is a lost cart. This project
inverts that.

| | Owner | When it happens |
|---|---|---|
| Add / remove / change quantity | Local device | Immediately, no request |
| Cart persistence | Local device (Hive) | Write-behind, after the UI updated |
| Reorder from history | Local device | Immediately, no request |
| Stock, price, availability | Server | On explicit validation / checkout |
| Resolving a disagreement | The user, via domain logic | After the diff is shown |

The interesting code is not the cart arithmetic — it is what happens when the server
comes back and says *"you have three of these, I have one, and the price went up."*

---

## Features

- **Local-first cart** — every mutation is computed in memory and rendered on the same frame
- **Persistent cart storage** — Hive-backed, restored at launch, tolerant of corrupt records
- **Immediate cart updates** — no network request for any quantity change
- **Server-side validation** — stock, price, availability and cart validity checked at checkout
- **Stock conflict handling** — requested vs. approved quantity, per line
- **Price change handling** — the price the user saw vs. the current price
- **Product availability handling** — discontinued and unknown products detected separately
- **Explicit reconciliation** — the diff is shown; nothing is applied until the user chooses
- **Reorder** — a past order becomes local cart state with no request, unavailable lines reported
- **Non-destructive failures** — a failed validation or order never touches the local cart
- **Cubit state management** — three focused cubits, no god object
- **Repository pattern** — the UI cannot tell Hive from HTTP
- **Feature-first clean architecture** — domain / data / presentation, one-way dependencies
- **112 tests** covering cart rules, persistence, validation, reconciliation, reorder, and the shared core toolkit

---

## Architecture

Feature-first, three layers per feature, dependencies pointing one way only.

```text
  AppRouter               one route table, typed arguments
     │
     ▼
  Widgets                 no business logic, no storage, no HTTP
     │  events                    ▲ states rendered by GenericStateBuilder
     ▼                            │
  Cubit                    ProductsCubit · CartCubit · CartValidationCubit · OrdersCubit
                           states composed of AsyncState<T> slices
     │                            ▲
     ▼  Result<T>                 │
  Repository                repository interface lives in domain/
     │                            │        (the only place exceptions are caught)
     ├──────────────┬─────────────┘
     ▼              ▼
  Local           Remote
  data source     data source
     │              │
     ▼              ▼
  Hive box       MockServer          ← in-process stand-in for a backend
```

Dependency rule: `presentation → domain ← data`. The domain layer imports nothing from
Flutter, Hive, or the server. `core/di/` wires the graph with `get_it` and contains no
logic; `getIt` is resolved only where a screen is created, never deeper in the tree.

### Where each concern lives

| Concern | Location |
|---|---|
| Cart business rules (merge, clamp, remove, totals) | `features/cart/domain/cart.dart` |
| Reconciliation rules | `features/cart/domain/reconciler.dart` |
| Verdict classification (what kind of conflict is this?) | `features/cart/data/cart_validation_dto.dart` |
| Reorder rules | `features/orders/domain/reorder_planner.dart` |
| Order snapshotting | `features/orders/domain/order_factory.dart` |
| Everything the server knows | `mock_server/mock_server.dart` |

No widget in this project performs a cart calculation. `CartSummary` renders
`cart.subtotalCents`, `cart.shippingCents` and `cart.totalCents` — it does not add
anything up, which is why the total on screen and the total sent to the server cannot
drift apart.

---

## Local-First Strategy

A cart mutation follows this path, and only this path:

```mermaid
flowchart TD
    A[User taps +] --> B[CartCubit]
    B --> C["Cart aggregate computes the new cart<br/>(pure, synchronous)"]
    C --> D[emit new state]
    D --> E[UI updates on this frame]
    C --> F[CartRepository.save]
    F --> G[(Hive)]
    G -- write failed --> H[Warn: may not survive a restart<br/>cart stays usable]
```

Three properties fall out of that ordering:

1. **The UI never waits.** `emit` happens before the write is awaited, so the frame is not
   blocked by I/O — and never by a request, because this path has no network in it at all.
2. **A failed write is not a rolled-back cart.** The user keeps their cart and gets a
   warning that it may not survive a restart. Losing work because a disk write failed is
   worse than a stale disk.
3. **Restart is just a read.** On launch `CartCubit.restore()` reads the persisted cart
   and emits it. This is the only moment the cart shows a loading state.

Server truth enters the cart through exactly one door: the user pressing an action on the
validation screen. Nothing else can overwrite local state.

---

## Server Validation

Validation is requested explicitly — on entering checkout — with the whole cart:

```json
{ "items": [ { "productId": "mechanical-keyboard", "quantity": 2, "unitPriceCents": 8900 } ] }
```

Sending the **client's price** is what makes drift detectable: the server compares it to
its own and reports the difference rather than quietly charging the new one.

Per line, the server reports raw facts (`exists`, `available`, `approvedQuantity`,
`currentUnitPriceCents`). The client classifies them into one verdict, most-blocking first:

| Verdict | Meaning |
|---|---|
| `notFound` | The server has never heard of this product |
| `unavailable` | Discontinued, or stock is zero |
| `quantityReduced` | Available, but less than requested |
| `priceChanged` | Quantity fine, price moved |
| `valid` | Server agrees with the local line |

Placing an order re-validates server-side. A cart approved a minute ago can still be
rejected if stock moved in between — that rejection comes back as the same verdict
structure, so the client handles it with the same reconciliation UI rather than a special
case.

---

## Reconciliation

This is the part the project exists for. Validation **reports**; it does not mutate.

```text
Local cart                          Server truth
──────────────────────────          ──────────────────────────
Wireless Headphones × 3             stock: 1
Mechanical Keyboard × 1  @ $89.00   price: $107.00
USB-C Hub × 1                       discontinued
Desk Mat × 2                        ✓

                        ↓ shown to the user

  ✓  Desk Mat              Valid — 2 × $19.90
  ⚠  Wireless Headphones   Quantity changed — you requested 3, only 1 available
  ⚠  Mechanical Keyboard   Price changed — was $89.00, now $107.00
  ✕  USB-C Hub             No longer available — will be removed

                        ↓ the user chooses

  [ Apply changes ]                  → CartReconciler.apply
  [ Remove unavailable items only ]  → CartReconciler.removeUnavailable
  [ Retry validation ]               → new round-trip, cart untouched
  [ Back to cart ]                   → nothing applied
```

`CartReconciler.apply` drops unfulfillable lines, lowers reduced quantities, adopts server
prices, and — importantly — **leaves lines the server did not mention untouched**, so a
partial response can never silently empty a cart. Applying re-validates automatically, so
the user sees the cart reach agreement rather than being told it did.

Both operations are pure functions over `(Cart, CartValidation) → Cart`. The screen calls
them through `CartCubit`; it never edits a cart itself.

---

## Reorder

```text
Order history → [Reorder into cart] → ReorderPlanner.plan(order, catalog in memory)
                                            │
                              ┌─────────────┴─────────────┐
                              ▼                           ▼
                     additions → local cart      skipped → shown to the user
                                    │                     (no longer sold / out of stock)
                                    ▼
                            user may now validate → server round-trip
```

Reorder is deliberately **local**: tapping it issues no request. The plan is computed from
the catalog the client already holds, prices come from the current catalog entry rather
than from the old order (so reordering never resurrects a stale price), and lines that
cannot be fulfilled are reported instead of dropped. Server agreement is a separate,
later, user-initiated step — the same distinction the whole project is about.

---

## Project Structure

```text
lib/
├── app/                     MaterialApp shell + theme
├── core/
│   ├── di/                  get_it wiring (registrations only)
│   ├── errors/              Failure (domain) and Exception (infrastructure) types
│   ├── result/              Result<T> = Success<T> | FailureResult<T>
│   ├── routes/              route names + central onGenerateRoute table
│   ├── state/               AsyncState<T> — one async slice
│   ├── storage/             LocalStorage interface + Hive implementation
│   ├── utils/               money, app_constants, extensions, validators
│   └── widgets/             GenericStateBuilder, StatusView, thumbnail
├── features/
│   ├── products/            catalog browsing
│   │   ├── domain/          Product, ProductsRepository
│   │   ├── data/            DTO, remote data source, repository impl
│   │   └── presentation/    ProductsCubit, list + details screens
│   ├── cart/                ★ the core of the project
│   │   ├── domain/          Cart (all rules), CartItem, validation entities, reconciler
│   │   ├── data/            Hive persistence, server validation, repository impl
│   │   └── presentation/    CartCubit, CartValidationCubit, cart + checkout screens
│   ├── orders/              history + reorder
│   │   ├── domain/          Order, ReorderPlanner, OrderFactory
│   │   ├── data/            local persistence
│   │   └── presentation/    OrdersCubit, history screen
│   └── dev_tools/           in-app mock-server scenario switcher
├── mock_server/             in-process backend (catalog, validation, orders)
└── main.dart

test/
├── app_flow_test.dart               widget-level: instant update, restart, conflict, offline
├── core/                            AsyncState, GenericStateBuilder, validators,
│                                      extensions, DI registration conventions
├── features/cart/domain/            cart rules, reconciliation
├── features/cart/data/              persistence round-trip, corruption, storage errors
├── features/cart/presentation/      CartCubit behaviour, typed-quantity dialog
├── features/cart/validation_flow_test.dart   end-to-end against the real mock server
└── features/orders/                 reorder planning + order history
```

---

## Mock Backend

The backend is **in-process and deterministic** — there is no server to start, no Docker,
no seeded database. `MockServer` owns a catalog of eight generic products and exposes three
operations (`fetchProducts`, `validateCart`, `placeOrder`) over simulated JSON with an
artificial latency and failure gate. Only data sources ever call it; the rest of the app
sees a repository.

Reconciliation is only interesting when the server actually disagrees, so the app ships a
scenario switch — the **server icon in the store's app bar**:

| Scenario | What the server does | What to try |
|---|---|---|
| Everything in sync | Agrees with the catalog | Checkout succeeds |
| Stock conflict | Wireless Headphones drop to 1 unit | Add 3, then validate |
| Price change | Mechanical Keyboard rises to $107.00 | Add 1, then validate |
| Product unavailable | USB-C Hub is discontinued | Add it plus another item, then validate |
| Network error | Every call fails | Validate, then confirm the cart is intact |

Switching a scenario mutates server state only. Your local cart is untouched — which is
exactly what makes the next validation show a diff.

---

## Getting Started

Requires Flutter 3.35+ (developed on 3.44, Dart 3.11).

```bash
git clone https://github.com/Mohmed-Hisham/flutter-local-first-cart.git
cd flutter-local-first-cart
flutter pub get
flutter run
```

Targets Android and iOS. No API keys, environment variables, or backend setup — the app is
fully runnable offline apart from the Flutter toolchain itself.

To see the local-first behaviour in a few taps:

1. Add a couple of products, then **kill the app and relaunch** — the cart is still there.
2. Change quantities in the cart and watch the totals move with no spinner.
3. Open the **server icon**, pick *Stock conflict*, then **Validate & checkout**.
4. Read the diff, press **Apply changes**, and watch the cart re-validate cleanly.
5. Switch to *Network error* and validate again — the failure is reported, the cart survives.

---

## Testing

```bash
flutter test                                   # 112 tests
flutter test test/features/cart/domain/        # cart rules + reconciliation only
flutter analyze                                # no issues
```

The suite is weighted toward business and state logic rather than widget trees:

| Area | What is asserted |
|---|---|
| Cart rules | merging, clamping to stock, per-line ceiling, decrement-to-removal, no negatives, derived totals, shipping threshold |
| Persistence | save/restore round-trip, quantity changes, clear, empty store, **corrupt records skipped**, storage read/write failures |
| CartCubit | state emitted **before** the write completes, write-behind persistence, failed write keeps the cart, restore paths |
| Validation | success, stock conflict, price change, unavailable, unknown product, empty-cart rejection, network failure |
| Reconciliation | quantity lowered, price adopted, unavailable removed, unmentioned lines untouched, mixed diff in one pass |
| Reorder | plan from catalog, current prices used, skip reasons, merge into an existing line, clamping |
| Orders | history persisted newest-first, price snapshot frozen, corrupt records survived |
| Widget flow | badge updates in a single frame, cart survives a restart, conflict UI, offline cart intact |
| Core toolkit | `AsyncState` transitions preserving data, `GenericStateBuilder` precedence, quantity validation against the domain ceiling, timestamp formatting, DI singleton/factory conventions |
| Typed quantity | prefilled field, over-stock entry rejected with the cart untouched, valid entry applied locally |

---

## Key Engineering Decisions

**The cart is local-first.** A cart is user-authored data; the network is not a reasonable
dependency for editing it. Every mutation is a pure function on an immutable `Cart`,
emitted synchronously and persisted afterwards.

**Persistence is write-behind and non-authoritative.** The UI is never blocked by the
write, and a failed write does not roll back state — it raises a warning. The stored cart
is what the client believes, not truth; the server re-checks it before any money moves.

**Prices are integer cents.** No floating-point drift in totals; formatting happens once,
at the UI edge.

**Cart items store a product snapshot.** The cart must render at launch from storage alone,
and reconciliation must be able to say "you saw $89.00, it is now $107.00" — both require
the price the user actually saw to be persisted, not just a product id.

**Reconciliation is explicit and lives in the domain.** `CartReconciler` is a pure function
the user triggers. Blindly replacing a cart with server state is how people end up buying
things they did not choose.

**Validation and the cart are separate cubits.** The cart stays interactive during a
round-trip, and a failed request has no code path that can touch cart state.

**Repositories are the only catch boundary.** `StorageException` / `NetworkException` never
escape the data layer; cubits see `Result<T>` and users see a sentence, never a stack trace.

**The mock server is in-process, not a local HTTP server.** It keeps the repo runnable with
`flutter run` alone, while the data-source boundary stays honest: swapping it for Dio would
change two files and nothing above them.

**States are slices, not sealed statuses.** Each cubit state composes `AsyncState<T>`
(loading flag, data, error) whose transitions preserve data unless it is explicitly
replaced. The distinction is load-bearing here: a failed **read** leaves the cart slice
with an error and no data, so the screen offers recovery; a failed **write** leaves the
cart intact and raises a warning above it. A single sealed status could not express both,
because it would have to blank a cart the user can still see and edit.

**A `GenericStateBuilder` renders every slice.** Loading / error / empty / content is four
branches, and the bug is always the forgotten one. Centralising them means each screen
declares only what is specific to it — what "empty" means for its data, what retry does —
and the precedence lives in one place: an error or a spinner takes over the screen only
when there is no data to show. The screens now contain no state branching at all.

**Validation rules restate domain limits, never copy them.** `Validators.quantity` reads
the per-line ceiling from `Cart.maxQuantityPerLine`, so the typed-quantity field and the
aggregate cannot drift apart. The validator exists for the error message and the early
rejection; `Cart` remains the thing that decides what a quantity change means.

**Navigation is one table.** Route names, argument types and the widget each route builds
live in `core/routes/`, and screens push through typed helpers. Beyond consistency this
removed real coupling: orders no longer imports the cart screen, cart no longer imports
checkout, products no longer imports orders.

**No code generation.** Hive TypeAdapters, JSON serializers and route generators were all
skipped in favour of hand-written mapping and a hand-written route table — the schema and
the route set are small, `build_runner` is not needed, and the mapping (including how
corrupt records are handled) stays readable in the diff.

---

## Screenshots

Captured from the app running on an iOS simulator — no setup needed to reproduce them.

| Store | Local cart | Reconciliation |
|---|---|---|
| ![Store](docs/screenshots/store.png) | ![Cart](docs/screenshots/cart.png) | ![Reconciliation](docs/screenshots/checkout.png) |
| Catalog with live stock | Totals derived from the cart aggregate; no request per tap | Local vs. server, with the choice left to the user |

| Validated cart | Mock server scenarios | Order history |
|---|---|---|
| ![Validated](docs/screenshots/validated.png) | ![Scenarios](docs/screenshots/scenarios.png) | ![Orders](docs/screenshots/orders.png) |
| Every line approved — checkout can proceed | Force a conflict on demand from inside the app | Past orders, each reorderable into the local cart |

---

## Limitations

Deliberate scope boundaries, not oversights:

- No authentication, payment, address, or search — this is a cart demo, not a storefront.
- Order history is written by the client and stored locally; a real backend would own it.
- Multi-device cart sync is out of scope: there is one device and one local cart.
- The catalog is fetched on demand and not cached, so the product list does need a
  connection — again, the *cart* is local-first, not the whole app.

---

## License

MIT — see [LICENSE](LICENSE).
