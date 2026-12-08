# services

The services of the example task app, the way a Fiber project writes them: a package that depends on [fiber_services](../../fiber/services/README.md) and nothing else. The Flutter app next to it, [app](../app/README.md), reads them through `package:services/services.dart`.

## The pubspec

```yaml
dependencies:
  fiber_services:
    path: ../../fiber_services

hooks:
  user_defines:
    sqlite3:
      source: sqlite3mc
```

That is all: the build and test tools come through `fiber_services`. The `path:` dependency keeps the example on the code of this repository, so the CI tests it against every change. A real project writes the same dependency in its git form, with `ref: v1.0.0`.

## What it shows

| File | What it shows |
| --- | --- |
| `lib/src/settings/app_preferences.dart` | Typed preferences: a `PreferenceBoolean`, a `PreferenceDateTimeOrNull`, and a `PreferenceObject<Cost>` stored as JSON |
| `lib/src/tasks/task_row.dart` | A `@Table(name: 'items')` model: the row of a task, which gets a typed table in `lib/gen/database/tables.g.dart` |
| `lib/src/tasks/task_service.dart` | The interface the app reads as `Services.tasks.task` |
| `lib/src/tasks/task_service_impl.dart` | A `@Service()` that opens the generated `ServicesTables` in `init()`, reads and writes the tasks through its typed table with no SQL written by hand, closes it in `dispose()`, logs with `logan` and records with `analytika` |
| `lib/src/tasks/task.dart`, `task_id.dart`, `cost.dart` | The model the app sees, with an extension type for its id and a `Cost` for its cost: the minor units and the currency code, since the services reach no `Money`, which belongs to the app |
| `lib/src/tasks/task_added.dart`, `task_completed.dart` | Typed `AnalytikaEvent`s, which keep the cost and never the title |
| `lib/src/cloud/sync_service_impl.dart` | A service that needs two others in its constructor, reads the network of the device through `daemon`, and records each skipped sync with `analytika.track(TasksSyncSkipped(reason))` |
| `lib/src/cloud/sync_result.dart` | A sealed result: `SyncDone` or `SyncSkipped` with a reason |
| `lib/src/privacy/consent_service_impl.dart` | The consent to the analytics, which the settings screen reads and sets as `Services.privacy.consent`: the app never reaches `Analytika` itself |
| `lib/src/clock/system_clock_service.dart` | An internal service: no getter in `Services`, but given to every constructor that asks for a `ClockService` |
| `lib/services.dart` | The library the app imports: the generated `FiberServices` and `Services`, the interfaces and the models, nothing else |
| `lib/testing.dart` | `package:fiber_services/testing.dart` again, so the tests of the app reach the test bed without depending on `fiber_services` |

## Generate

From this folder:

```sh
dart run fiber_services:build
```

It writes `lib/gen/services.g.dart` and `lib/gen/database/tables.g.dart`, and appends a version to `lib/gen/database/schema.g.dart` when `TaskRow` changed. Run it again after you add, rename or move a service or change a model, or keep `dart run fiber_services:watch` running. Commit the history file with the code: the database of a user who updates the app is upgraded from it.

## Test

```sh
flutter test
```

The tests start the real services with `FiberServicesTestBed` of `package:fiber_services/testing.dart`, on a database in memory and no device, and release them at the end of each test. `test/support/services_bed.dart` holds the helpers: `startServices()`, `reportNetwork()` built on `Daemon.instance.debugOverride`, and the lists of what was logged and tracked.

- `test/tasks/task_service_test.dart` adds, toggles and removes tasks, and reads the rows, the logs, the events and the preferences they leave.
- `test/cloud/sync_service_test.dart` plays a phone with no network, behind a login page, on a metered network and online, and a second sync while the first runs.
