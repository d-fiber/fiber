# app

The example task app, the way a Fiber project writes it: a Flutter app that depends on [fiber_app](../../fiber/app/README.md) and on its own services package, [services](../services/README.md). It lists tasks with their cost, compares them with a budget, and syncs them when the network allows it. Its texts are in English and French.

## The pubspec

```yaml
dependencies:
  fiber_app:
    path: ../../fiber_app
  flutter:
    sdk: flutter
  services:
    path: ../services

flutter:
  uses-material-design: true
  assets:
    - assets/
    - assets/images/

hooks:
  user_defines:
    sqlite3:
      source: sqlite3mc
```

There is no `dev_dependencies` section. `dart run fiber_app:assets` wrote the `assets` lines, and `uses-material-design` bundles the Material icons the screens use. Next to it, `analysis_options.yaml` is `include: package:fiber_app/lints.yaml`, and `devtools_options.yaml` turns on the provider tab of DevTools.

## What it shows

| File | What it shows |
| --- | --- |
| `lib/main.dart` | The `main` of every Fiber app: `runApp` on a `FiberApp`, which starts `FiberServices.initialize`, then the app side, then creates the router, so it follows the screens for the logs and the analytics. `GlobalMaterialLocalizations.delegates` give the texts of the Material widgets, and `builder` their theme |
| `lib/src/features/tasks/tasks/tasks_view.dart` | A screen built once by `Provider`, with `ProviderBuilder`s that rebuild on their `select` and a `Tracked` button. The view is the only class of its file |
| `lib/src/features/tasks/tasks/widgets/` | The parts of that screen, one file each: the total against the budget, the list with an image from `Assets`, and the tile of a task with its price written by `Format.currency` |
| `lib/src/features/tasks/tasks/tasks_provider.dart` | The state of the list and its `ProviderNotifier`, in one file: the provider follows the observables of a service and notifies only on a real change, and `TasksStateExtension` computes what the view shows |
| `lib/src/features/tasks/add_task/add_task_view.dart` | A second screen of the same domain, in a folder of its own next to `tasks/`, opened with `context.navigator.tasks.addTask()` |
| `lib/src/features/tasks/add_task/add_task_provider.dart` | A form checked in the provider, with `logan.warning`. The provider records no analytics: the capture records the taps, and the services record the events |
| `lib/src/features/settings/widgets/sync_result_tile.dart` | The result of the last sync, a sealed class switched over, in the `widgets/` folder of its feature |
| `lib/src/features/settings/settings_provider.dart` | A sync asked from the screen, a sealed result switched over, and the consent to the analytics, read and set through `Services.privacy.consent` |
| `lib/src/common/cost_money.dart` | The `Cost` of the services turned into the `Money` the screens write and compare, and back: the services hold plain values, the kits belong to the app |
| `lib/src/common/strings.csv` | The texts, one row per string and one column per language. It stays there: the lints report a CSV file anywhere else |

## Generate

From this folder:

```sh
dart run fiber_app:build
dart run fiber_app:strings lib/src/common/strings.csv
dart run fiber_app:assets
```

They write `lib/gen/app_routes.g.dart`, `lib/gen/strings.g.dart` and `lib/gen/assets.g.dart`. The services are generated in their own package.

## Test

```sh
flutter test
```

- `test/tasks/` and `test/settings/` test each provider alone with `notifierTest` of `package:fiber_app/testing.dart`, on the fakes of `test/support/`, and check how many times it notifies.
- `test/app_test.dart` starts the app as `main` does, on `FiberServicesTestBed` (reached through `package:services/testing.dart`), in English. It adds a task through the form, checks its price, its row, its log and its tap, hides the done tasks, syncs online and offline with `Daemon.instance.debugOverride`, turns on the analytics, releases everything, and shows the app on fake services put in place with `Services.register`.

## Run it

The example has no platform folders. To run it on a device, create them first, from this folder:

```sh
flutter create --empty .
flutter run
```
