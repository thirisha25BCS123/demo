# Architecture

PlayPath follows a pragmatic layered architecture: presentation depends on an
application controller, the controller depends on a repository contract, and
the repository implementation owns storage details. Nothing points the other
way.

```
┌──────────────────────────────────────────────────────────────┐
│ Presentation   screens, sheets, dialogs, shared widgets       │
├──────────────────────────────────────────────────────────────┤
│ Application    AppController (ChangeNotifier)                │
├──────────────────────────────────────────────────────────────┤
│ Domain         models, enums, catalogues, validation rules   │
├──────────────────────────────────────────────────────────────┤
│ Data           PlayPathRepository ← LocalPlayPathRepository  │
├──────────────────────────────────────────────────────────────┤
│ Platform       SharedPreferences · SecureStorage · Crypto    │
└──────────────────────────────────────────────────────────────┘
```

## Layer responsibilities

### Presentation (`lib/features/*/presentation`, `lib/shared/widgets`)

- Renders state and forwards intents. It never reads storage or computes
  permissions.
- Reusable primitives (`MilestoneCard`, `ProgressRing`, `SectionHeader`,
  `EmptyStateView`, `ResponsiveContainer`) live in `shared/widgets`.
- Responsive decisions use `MediaQuery` width and the breakpoints in
  `AppSpacing` (720 px tablet, 1100 px desktop).

### Application (`lib/app`)

- `AppController` is the single mutation gateway. It validates input, checks
  RBAC, appends audit events, updates the immutable `AppSnapshot`, then persists.
- `PlayPathApp` owns theme selection, the PIN gate, and lifecycle auto-lock.

### Domain (`lib/features/milestones/domain`)

- Immutable models with explicit `toJson` / `fromJson`.
- `AppSnapshot` is the persisted aggregate root.
- Catalogues (`milestone_catalog`, `play_activities_catalog`) are static,
  auditable content.

### Data (`lib/data`)

- `PlayPathRepository` is the seam for alternative backends.
- `LocalPlayPathRepository` composes storage, encryption, schema migration,
  PIN hashing, and logging.

### Core (`lib/core`)

Cross-cutting infrastructure: configuration, dependency wiring, typed
failures, logging, security primitives, theming, and age math.

## State management

The app uses `ChangeNotifier` with constructor-injected dependencies and
`ListenableBuilder`. This keeps the data flow explicit and synchronous, avoids
global mutable state, and is easy to test. The controller API is intentionally
backend-agnostic; a state-management or routing package can be layered on
without touching domain or data code.

## Persistence

1. `AppController` mutates an immutable `AppSnapshot`.
2. `LocalPlayPathRepository` serialises it to JSON.
3. `EncryptedEnvelope` encrypts and authenticates the payload with
   AES-256-GCM, binding schema version and timestamp as AAD.
4. `SharedPreferences` stores the ciphertext envelope.
5. On load, `SchemaMigrator` upgrades older payloads before deserialisation.
6. Legacy HMAC-SHA256 envelopes are verified, then transparently re-sealed as
   encrypted envelopes.

## Security boundaries

- All user text passes `InputValidator` (control-character stripping, length
  limits, typed failures).
- Permissions are centralised in `PermissionPolicy`; UI affordances and
  controller mutations both consult it.
- Secrets never enter the snapshot or export payload.
- Audit events are appended to the snapshot for caregiver-visible history.

## Testing strategy

- Pure unit tests for age math, validation, permissions, PIN hashing, and both
  envelope formats.
- Repository tests with mocked preferences and in-memory secure storage,
  including tamper detection and legacy migration.
- Widget tests for phone navigation, desktop sidebar, and the PIN gate.

## Extension points

| Goal | Touch |
|---|---|
| Cloud sync | Implement `PlayPathRepository` with a remote data source |
| New domain content | Add to the static catalogues |
| New screen | Add a feature folder and a destination in `PlayPathApp` |
| New role/permission | Extend `CaregiverRole` / `AppPermission` and the policy matrix |
| Stronger key storage | Swap `SecureStorageService` implementation |
