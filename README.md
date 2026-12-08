# Fiber

Fiber is the runtime of our Flutter apps, packed into two dependencies: [fiber_app](fiber/app/README.md) for the widget side and [fiber_services](fiber/services/README.md) for the service side. You get MVVM screens that rebuild only what changed, routes and services generated from your classes, typed preferences, an encrypted database, a persistent job queue, encrypted logs and local analytics, and prices and dates in the user's language.

This repository holds both umbrella packages, every package they are made of, and an [example](example) shaped exactly like a real project. Apps do not get Fiber from pub.dev. They get it from git, with a release tag.

## Why

Each app used to choose, wire and update a dozen packages on its own: state management, routing, a service locator, preferences, logs, analytics, formatting. Each one had its own setup in `main`, its own observer to add to the router, and its own version to keep in step with the others. A forgotten step did not crash. It just quietly lost data, like log entries with no screen.

Fiber makes those choices once. The packages are built to work together (logan and analytika share one encrypted database, `FiberServices` starts them before your services, and `FiberApp` adds their observers to every router), and they are released together under one tag.

## A Fiber project

A project is a small monorepo with two packages side by side:

```
my_project/
  services/   a package: your @Service classes, preferences and database tables
  app/        the Flutter app: screens, providers, routes, strings and assets
```

`services` depends on `fiber_services` and nothing else. `app` depends on `fiber_app` and on `../services`. The services never see a widget, and the app never sees an implementation: it reads the interfaces that `services` exports.

Inside `app/`, `lib/` always has the same shape, and the lints report any file out of it as an error:

```
lib/
  gen/                    what the generators write
  src/
    common/strings.csv    the texts, and what the screens share
    features/             one folder for each screen: its view, its provider, its widgets/
  main.dart               the start, and the app on its router
```

The [example](example) is that layout, with a small task app: [example/services](example/services) and [example/app](example/app). The app has no platform folders: run `flutter create --empty .` in `example/app` before `flutter run`.

## Start a new app

The [fiber](fiber/cli/README.md) command writes that layout for you. Install it from this repository, at the tag of the release:

```sh
dart pub global activate --source git https://github.com/<organization>/caleb.git \
  --git-path fiber/cli --git-ref v1.0.0
```

Then create the project:

```sh
fiber create my_app
cd my_app/app
flutter run
```

`fiber create` writes `services/` and `app/` as described below, with both pubspecs on the tag of the command, the `hooks` block, the lints, `main.dart`, one service, one screen, the strings and an image. It runs `flutter create` for the platform folders, then fetches the dependencies and writes the generated files. `--org` sets the assets identifier and `--platforms` the platforms. Each GitHub Release also carries a compiled `fiber` for Linux, macOS and Windows.

From then on, `fiber build`, `fiber watch`, `fiber test`, `fiber fix --all`, `fiber feature`, `fiber strings`, `fiber assets` and `fiber doctor` work from any folder of the project. The sections below show what it writes, for a project set up by hand.

## Install

### services/pubspec.yaml

This is the whole file. The generators, the test kit and Flutter all come through `fiber_services`.

```yaml
name: services
publish_to: none

environment:
  sdk: ">=3.13.0 <4.0.0"

dependencies:
  fiber_services:
    git:
      url: https://github.com/<organization>/caleb.git
      path: fiber/services
      ref: v1.0.0

hooks:
  user_defines:
    sqlite3:
      source: sqlite3mc
```

### app/pubspec.yaml

```yaml
name: app
publish_to: none

environment:
  sdk: ">=3.13.0 <4.0.0"

dependencies:
  fiber_app:
    git:
      url: https://github.com/<organization>/caleb.git
      path: fiber/app
      ref: v1.0.0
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

There is no `dev_dependencies` section: the test kit and the commands come with `fiber_app`. The `assets` lines are written for you by `dart run fiber_app:assets`, and `uses-material-design` bundles the Material icons.

A few things to know:

- **Use one `ref` everywhere.** `fiber_app` and `fiber_services` share inner packages (logan, analytika, observable, parity), and pub refuses one package coming from two different refs. There is a single tag per release, such as `v1.0.0`, that holds every package.
- **The `hooks` block goes in both pubspecs.** It turns on the encryption of the database, the logs and the analytics. Dart reads it only from the package you run, so the app needs it to ship, and the services package needs it for its own tests.
- **Do not add a package of `packages/`, such as navigator, database or logan.** Only `fiber_app` and `fiber_services` declare them: they bring them at the version they were tested with and export what each side may use. `fiber doctor` fails on such a dependency, the `import_through_umbrella` rule reports an import of one, and the CI of this repository holds every pubspec outside `packages/` to the same rule.

### Next to the app pubspec

`app/analysis_options.yaml` turns on the lint rules of the repository and the [fiber_app_lints](fiber/app/doc/lints.md) plugin in one line:

```yaml
include: package:fiber_app/lints.yaml
```

`app/devtools_options.yaml` turns on the provider tab of DevTools:

```yaml
extensions:
  - fiber_app: true
```

## Commands

| Where | Command | What it writes |
| --- | --- | --- |
| `services/` | `dart run fiber_services:build` | `lib/gen/services.g.dart`, with `FiberServices` and `Services` |
| `services/` | `dart run fiber_services:watch` | The same, again on each change |
| `app/` | `dart run fiber_app:build` | `lib/gen/app_routes.g.dart`, the routes of your `@NavigatorView` screens |
| `app/` | `dart run fiber_app:watch` | The same, again on each change |
| `services/`, `app/` | `dart run fiber_services:fix`, `dart run fiber_app:fix` | The quick fixes of the lint rules, applied to the whole package or to the files given |
| `app/` | `dart run fiber_app:strings lib/src/common/strings.csv` | `lib/gen/strings.g.dart`, the class `S` of your texts |
| `app/` | `dart run fiber_app:assets` | `lib/gen/assets.g.dart`, the class `Assets`, and the asset folders of `pubspec.yaml` |

`fiber_app` also has `strings_unused`, `strings_clean`, `assets_unused` and `assets_clean`, to find and remove what the code no longer uses. The `fiber` command runs each of them from any folder of the project: `fiber build`, `fiber watch`, `fiber strings`, `fiber strings unused`, `fiber assets clean`, and so on. Run the generators again whenever you add a service, a screen, a string or an asset, and commit what they write.

## Start the app

`main` is the same in every Fiber app:

```dart
import 'package:fiber_app/fiber_app.dart';
import 'package:services/services.dart';

import 'gen/app_routes.g.dart';
import 'gen/strings.g.dart';

Future<void> main() async {
  await FiberServices.initialize();
  await runApp(app());
}

FiberApp app() {
  return FiberApp(router: router(), title: () => S.app.title);
}
```

`runApp` and `FiberApp` come from fiber_app, `router` from the routes it generates, and `S` from the strings. `FiberServices` is generated into your services package, and `services.dart` exports it. The order is the job of `main`, and it matters. `FiberServices.initialize` comes first: it makes sure the Flutter binding exists, opens the encrypted database, starts the logs, the preferences, the analytics and the jobs, then creates your services, each after the services its constructor asks for. `runApp` then starts the app side: it loads `Format`, starts the capture of the analytics and makes every `AppRouter` report its screens to the logs and the analytics. Only then does it show the app. The router reads those observers when it first shows, so it may be created before `runApp`. `FiberApp` takes four parameters, the router, the title, the languages and a builder, and builds `FiberWidgetsApp` inside an `AnalytikaRoot`, which records the sections, the scroll and the errors of each screen, with no code in the views.

The services tell where they are with `isInitialized`, an `Observable<bool>` like every state of the repo: `FiberServices.isInitialized.value` reads it now, and `FiberServices.isInitialized.stream` follows it. `FiberApp` is only the widget, with no static API. Keep the services first: the first screen reads them, and the getters of `Services` throw until they run. Started late, the app side loses nothing, since the capture and the logs keep what they record in memory until the services open.

## A guided tour

The example is a task app: a list of tasks with a cost, a budget, and a sync that waits for a good network. Each step below points to the file that shows it.

### 1. Preferences

Preferences are declared once, typed, and loaded by `FiberServices.initialize()` before the first service starts. [app_preferences.dart](example/services/lib/src/settings/app_preferences.dart) has a `PreferenceBoolean`, a `PreferenceDateTimeOrNull`, and a `PreferenceObject<Cost>` for the budget, a `Cost` being the minor units and the currency code the services keep, which the app turns into `Money`:

```dart
static final PreferenceBoolean showDone = PreferenceBoolean(
  key: 'show_done',
  defaultValue: true,
);
```

They stay inside the services package: the app reads and changes them through the services.

### 2. A service

A service is an interface the app reads, and a class marked `@Service()` that extends `ServiceImpl`. [task_service.dart](example/services/lib/src/tasks/task_service.dart) is the interface, and [task_service_impl.dart](example/services/lib/src/tasks/task_service_impl.dart) keeps the tasks in a table of the shared encrypted database. The table comes from one annotated model, [task_row.dart](example/services/lib/src/tasks/task_row.dart). Its field `id` is the key, which the database assigns:

```dart
@Table(name: 'items')
final class TaskRow {
  final TaskId id;

  final String title;

  const TaskRow({required this.id, required this.title, /* ... */});

  // ...
}
```

The command that writes `Services` also writes the tables of every `@Table` model of the package, with their migrations and their typed queries, so the service writes no SQL:

```dart
@Service()
final class TaskServiceImpl extends ServiceImpl implements TaskService {
  TaskServiceImpl(this._clock);

  @override
  Future<void> init() async {
    _database = await ServicesTables.open();
    _reload();
    logan.info(message: '${_tasks.value.length} tasks loaded.', tag: _tag);
  }

  @override
  Future<void> toggle(TaskId id) async {
    final task = _database.items.find(id);
    if (task == null) {
      return;
    }
    _database.items
        .where((o) => o.id.eq(id))
        .update((o) => o.isDone(!task.isDone)..updatedAt(_clock.now()));
    _reload();
  }
}
```

The file lives in `lib/src/tasks/`, so the app reads it as `Services.tasks.task`. `logan` and `analytika` are getters of `ServiceImpl`: nothing to inject. Each change is recorded with a small typed event, such as [TaskAdded](example/services/lib/src/tasks/task_added.dart), which keeps the `Cost` of the task and never the title.

### 3. Services that need services

[SyncServiceImpl](example/services/lib/src/cloud/sync_service_impl.dart) asks for the task service and a clock in its constructor, and gets them: it is created after them. It reads the network of the device through `daemon` before each sync. Its answer is a sealed [SyncResult](example/services/lib/src/cloud/sync_result.dart), so the screen switches over it with no default.

The clock is an internal service ([system_clock_service.dart](example/services/lib/src/clock/system_clock_service.dart)): `@Service(internal: true)` keeps it out of `Services`, but every constructor that asks for a `ClockService` gets it.

### 4. What the app sees

[services.dart](example/services/lib/services.dart) exports the generated file, the interfaces and the models, and nothing else. The implementations, the preferences, the tables and their rows stay private to the package.

### 5. A provider

Each screen is a feature: a folder of `lib/src/features/` with its view, its provider and a `widgets/` folder for the rest, and a domain with two screens gets a folder per screen, such as `lib/src/features/tasks/tasks/` and `lib/src/features/tasks/add_task/`. The provider is a `ProviderNotifier` over a plain state class, both in one file named after them. [tasks_provider.dart](example/app/lib/src/features/tasks/tasks/tasks_provider.dart) holds `TasksState` and `TasksProvider`: the provider gives the state the values of the task service when the screen opens, keeps the service in `final _tasks = Services.tasks.task;`, follows its streams and notifies only when a value really changed, and `TasksStateExtension` computes what the view shows. [add_task_provider.dart](example/app/lib/src/features/tasks/add_task/add_task_provider.dart) logs a refused form with `logan.warning`: a provider writes with the same `logan` as a service. It records no analytics itself: the capture records the taps and the screens, and a custom event is recorded by the service that knows it happened, as [sync_service_impl.dart](example/services/lib/src/cloud/sync_service_impl.dart) does for a skipped sync. The consent goes through a service too, [consent_service.dart](example/services/lib/src/privacy/consent_service.dart). The [lint rules](fiber/app/doc/lints.md#providers) check this layout. Of logan, the app only sees the writing: reading the logs belongs to the services.

### 6. A screen

[tasks_view.dart](example/app/lib/src/features/tasks/tasks/tasks_view.dart) is built once by `Provider`. It holds the view alone: the total and the list are [widgets](example/app/lib/src/features/tasks/tasks/widgets) of their own. Only the parts wrapped in `ProviderBuilder` rebuild, each when the value its `select` returns changes:

```dart
ProviderBuilder<TasksProvider>(
  select: (provider) => provider.state.showDone,
  builder: (provider) {
    return SwitchListTile(
      title: Text(S.tasks.showDone),
      value: provider.state.showDone,
      onChanged: (isShown) => provider.setShowDone(isShown),
    );
  },
),
```

A function that builds a widget is a block with `return`; `=>` stays for what only calls or reads, like the `select` and the `onChanged` above.

`@NavigatorView(name: 'tasks', initial: true)` makes it the first route, and the form of `add_task/` opens with `context.navigator.tasks.addTask()`. The add button is wrapped in `Tracked`, so its taps reach the analytics under the name `add_task`. Prices go through `Format.currency.format`, in the language of the app.

### 7. Texts and assets

The texts live in one CSV file, [strings.csv](example/app/lib/src/common/strings.csv), at `lib/src/common/strings.csv` and nowhere else, one row per string and one column per language:

```
group;id;en;fr
tasks;title;Tasks;Tâches
tasks;show_done;Show done tasks;Afficher les tâches faites
```

`dart run fiber_app:strings lib/src/common/strings.csv` turns it into `S.tasks.title`, in the language of the phone. `dart run fiber_app:assets` turns `assets/images/empty_tasks.png` into `Assets.images.emptyTasks`, an image that builds its own widget: `Assets.images.emptyTasks.image(height: 96)`. A JSON, CSV or text file loads itself with `await Assets.data.products.get()`, and an SVG draws itself with `.svg()`.

### 8. The app and its start

[main.dart](example/app/lib/main.dart) holds `main` and the `FiberApp` it runs, with its four parameters: the router, which `app()` creates once with the generated `router` function and which lives as long as the app, the title, read again when the language changes, the languages and the builder. The router reads the observers of the logs and the analytics when it first shows, after `runApp` added them, so it gets them with nothing to pass. `FiberWidgetsApp` brings no design: the example gives the texts of Material to its `AppBar` and `TextField` with `GlobalMaterialLocalizations.delegates`, and its theme with `builder`.

## Testing

**The services** are tested on the real code, in memory. `FiberServicesTestBed.start` of `package:fiber_services/testing.dart` runs the generated `FiberServices.initialize` on a database in memory and no device, and releases everything at the end of the test ([task_service_test.dart](example/services/test/tasks/task_service_test.dart)):

```dart
test('an added task is kept in the database and logged', () async {
  // Arrange
  final bed = await FiberServicesTestBed.start(
    initialize: FiberServices.initialize,
    dispose: FiberServices.dispose,
  );

  // Act
  await Services.tasks.task.add(title: 'Buy bread', cost: bread);

  // Assert
  expect(bed.database.select('SELECT title FROM tasks_items'), hasLength(1));
});
```

What the device reports is replaced with `Daemon.instance.debugOverride`, which is how [sync_service_test.dart](example/services/test/cloud/sync_service_test.dart) plays an offline phone or a metered network.

**The providers** are tested alone with `notifierTest` of `package:fiber_app/testing.dart`, on fake services put behind `Services` by [withFakes](example/app/test/support/fake_services.dart) ([tasks_provider_test.dart](example/app/test/tasks/tasks/tasks_provider_test.dart)):

```dart
notifierTest<TasksProvider>(
  'hiding the done tasks keeps the open ones only',
  build: () => withFakes(tasks: hiding, build: TasksProvider.new),
  act: (provider) async {
    await provider.setShowDone(false);
    await pumpEventQueue();
  },
  expectNotifies: 1,
);
```

**The whole app** starts in a widget test as `main` does: the services on the test bed, inside `tester.runAsync`, then the `FiberApp` with `tester.pumpFiberApp`, which starts the app side as `runApp` does and undoes it at the end of the test ([app_harness.dart](example/app/test/support/app_harness.dart)). The app does not depend on `fiber_services`, so the services package re-exports the bed in [testing.dart](example/services/lib/testing.dart). A test that only needs fakes puts them behind the real getters with `Services.register<TaskService>(fake)`.

## The packages

| Package | What it does | How a project gets it |
| --- | --- | --- |
| [fiber_app](fiber/app/README.md) | The app side in one dependency: `runApp` and `FiberApp`, the routes builders, the test kit, the lints and the commands | git dependency of the app |
| [fiber_services](fiber/services/README.md) | The services side in one dependency: services generated from `@Service` classes, the device read by its native code, the jobs and the preferences, the builders of `FiberServices` and `Services`, and the test bed | git dependency of the services |
| [fiber_cli](fiber/cli/README.md) | The `fiber` command: creates a project, and runs its commands from any folder | `dart pub global activate` from git, or the executable of a release |
| [provider](fiber/app/doc/provider.md) | MVVM state: a screen built once, only the `ProviderBuilder` parts rebuild; part of fiber_app, in `fiber/app/lib/src/state` | fiber_app |
| [provider testing](fiber/app/doc/provider.md#testing) | Notifier tests, rebuild expectations, monkey tests and performance budgets for provider | `package:fiber_app/testing.dart` |
| [navigator](fiber/app/doc/navigator.md) | Routes generated from `@NavigatorView` screens, typed navigation on `context.navigator` | fiber_app |
| [format](fiber/app/doc/format.md) | Dates, relative times, numbers, prices, durations and units in the language of the app; part of fiber_app, in `fiber/app/lib/src/values/format` | fiber_app |
| [money](fiber/app/doc/money.md) | `Money` and `Currency`: exact amounts in minor units; part of fiber_app, in `fiber/app/lib/src/values/money` | fiber_app |
| [measure](fiber/app/doc/measure.md) | `Length`, `Mass`, `Temperature`, `DataSize` and other typed measures: conversions, rounding to a step, parsing; part of fiber_app, in `fiber/app/lib/src/values/measure` | fiber_app |
| [kit_common](fiber/app/doc/kit_common.md) | What format, measure and money share: `TaggedLanguage`, `LocaleTag`, exact rounding and sharing, and the download of CLDR for their generators; part of fiber_app, in `fiber/app/lib/src/values/kit_common` | fiber_app, which exports `TaggedLanguage` and `RoundingMode` |
| [service_core](fiber/services/doc/service_core.md) | Services generated from `@Service` classes; the device: network, battery, window and the other parts of `Daemon`, read by its native code on Android, iOS, macOS, Windows and Linux, which a service reads through the `daemon` getter of `ServiceImpl`; and the jobs: a persistent, typed queue of `@Job` tasks run by priority with retries, requirements, dependencies, unique keys and periodic jobs; and the preferences: typed values kept in a table of the encrypted database, read at once as observables; part of fiber_services, in `fiber/services/lib/src` | fiber_services |
| [logan](packages/core/log/README.md) | Encrypted logs, one run per launch, exported as JSON | fiber_services, and fiber_app for the writing only |
| [analytika_foundation](packages/shared/analytika/foundation/README.md) | What both sides of the analytics share: the tables of the module `analytika` in the encrypted database, their values and DAOs, and the contracts through which the screens recorded by the app join the sessions of the services | fiber_app and fiber_services, through the two packages below |
| [analytika_services](packages/shared/analytika/services/README.md) | Local, encrypted analytics: runs and their device, sessions, consent, custom events, and every read, report, export, send and deletion of what was recorded | fiber_services |
| [analytika_app](packages/shared/analytika/app/README.md) | The capture of the analytics from the UI: taps, rage taps, scrolls, focus, screens and sections, and the visits they produce, which it only writes | fiber_app, which exports the capture |
| [database](packages/database/README.md) | One encrypted SQLite database shared by the packages that store data | fiber_services |
| [network_media_foundation](packages/shared/network_media/foundation/README.md) | The stored side of the media fetched from the network, shared by both sides: the table of entries of every kind, the files streamed to the disk, the eviction under a budget, the folder of each kind and the signal of what the services removed | fiber_app and fiber_services, through the two packages below |
| [network_media_services](packages/shared/network_media/services/README.md) | What the app keeps of the media of the network, as the services see it: `NetworkMediaStore` lists the media, gives the room each kind takes, and deletes them on demand, all, by kind, one URL, the expired ones, the ones unused for a time or over a budget | fiber_services |
| [json](packages/core/json/README.md) | `@Json` models: the builder writes their `fromJson` and `toJson`, and a JSON that does not fit names the key at fault | fiber_services |
| [observable](packages/core/observable/README.md) | Values a view reads now and follows after: `ObservableInt`, `ObservableIntOrNull`, `ObservableList` and friends | both |
| [parity](packages/core/parity/README.md) | Value equality without code generation: `Parity` compares, hashes and prints a class from its `props`, deeply through collections, and a lint reports a field left out | both |
| [network_media_app](packages/shared/network_media/app/README.md) | network_image: images of URLs kept on the device for a time you choose and under a budget, with the blurhash of each image, drawn by `NetworkImageView` | fiber_app, which exports all of it |
| [assets](fiber/app/doc/assets.md) | Typed assets (`Assets.images.logo.image()`, `await Assets.data.products.get()`), fonts, shaders, Lottie animations, sounds and JSON read into a model, and a list of unused ones | `dart run fiber_app:assets` |
| [strings](fiber/app/doc/strings.md) | Translations from a CSV file, as typed getters (`S.common.next`) | `dart run fiber_app:strings` |
| [lints](fiber/app/doc/lints.md) | Analyzer plugin with the rules of the app side of a Fiber project, and those of provider, like a `select` that misses what the builder reads | `package:fiber_app/lints.yaml` |
| [services_lints](fiber/services/lints/README.md) | Analyzer plugin with the rules of the services side of a Fiber project | `package:fiber_services/lints.yaml` |
| [lint](packages/lint/README.md) | The rules both plugins check, such as `prefer_arrow_body` | fiber_app_lints and services_lints |
| [provider_devtools](fiber/app/devtools/README.md) | The DevTools extension of provider: rebuild timeline, builders and notifiers, graph | ships inside fiber_app |

The `provider` above is the state management of Fiber, not the `provider` package of pub.dev. An app of Fiber must not depend on pub.dev's `provider`: the names clash, and `fiber doctor` warns about it.

## How the repository is organized

```
fiber/                     what a project uses
  app/                     fiber_app, the app side in one package: provider, navigator, assets, strings, format with money and measure, network_image (from network_media_app) and the capture of the analytics
    devtools/              fiber_provider_devtools: the source of the provider tab of DevTools
  services/                fiber_services, the services side in one package: service_core with the device, its native code, the jobs and the preferences
    lints/                 fiber_services_lints: the analyzer plugin of the services side
  cli/                     fiber_cli, the fiber command
example/
  services/                the services of the example, on fiber_services alone
  app/                     the example app, on fiber_app and ../services
packages/                  the packages of Fiber, by family
  core/                    observable, parity, logan, json (fiber_json): the building blocks of both sides
  database/                fiber_database: what is stored on the device and how, with its example and its DevTools extension
  shared/                  the data features both sides use, three packages each
    analytika/             foundation (the tables, the DAOs, the link of the screens to the sessions), app (the capture and the visits, for fiber_app), services (Analytika: sessions, consent, events, reads, sends and deletions, for fiber_services)
    network_media/         foundation (the table, the files, the eviction), app (network_image, for fiber_app), services (NetworkMediaStore, for fiber_services)
  lints/                   common: the rules both analyzer plugins check
tool/ci/                   the Dart scripts the CI runs (affected packages, rule checks, releases)
.github/                   the workflows and the shared Flutter setup action
analysis_options.yaml      the lint rules every package includes
```

Each folder of `packages/` is a family: the packages that do the same kind of work. `database` is the one package that stands alone at the top of `packages/`: every package that stores something builds on it. An analyzer plugin goes in `lints/`. A DevTools extension is not a family: its source is a package of its own in the `devtools/` folder of the package that ships it, like `example/`, and is built into `extension/devtools/` of that package. The folders say nothing of the side that uses a package: the umbrellas do, by what they export.

What is written for the app side only lives in `fiber/app`, with the kits `format`, `money` and `measure`. The services side never depends on it: fiber_services exports neither money nor measure, and a service keeps an amount or a measure in plain values, which the app turns into `Money` or a measure to write them. `dart run bin/check_services_app.dart`, from `tool/ci`, fails when fiber_services, the services of the example or a package of `core/`, `database/`, `services/` or `shared/` declares fiber_app.

A data feature that the app records and the services manage lives in `shared/<name>/`, as three packages side by side. `foundation` holds what is stored: the tables, the models and the files, used by both sides. `app` holds the whole cycle the app needs, the widgets included, and only records: it never manages what is stored. `services` lets the services manipulate what is stored: list it, measure it, send it, delete it. `app` and `services` depend on `foundation` and never on each other, nor on fiber_app or fiber_services: fiber_app exports the `app` package, fiber_services exports the `services` package. network_media is the first: the images an app shows are kept by `fiber_network_media_app`, and a settings screen clears them through `NetworkMediaStore` of `fiber_network_media_services`. analytika is the second: `fiber_analytika_app` follows the screens, the taps and the scrolls and writes the visits they produce, while `fiber_analytika_services` starts the sessions, holds the consent, records the custom events and reads, sends and deletes everything. The sessions are the services' and the screens are the app's, so they meet through `AnalytikaLink` of the foundation, never through each other, and the app writes only through `package:fiber_analytika_foundation/recording.dart`, which reads and deletes nothing.

`dart run bin/check_shared_packages.dart`, from `tool/ci`, keeps the two sides apart for every folder of `shared/`: an `app` package, like fiber_app, never declares fiber_services nor a `services` package, a `services` package, like fiber_services, never declares fiber_app nor an `app` package, `dev_dependencies` included, and a `foundation` declares neither side. It also fails when the `lib/` of the app side imports a foundation through a library that foundation keeps for the services, such as the DAOs of analytika.

Packages depend on each other through `path:`, so a change is seen everywhere at once. The example does too, so the CI always tests it against the code of the same commit.

A family is not a layer: a package may depend on a package of any other family, as long as no dependency loops back. logan, in `core/`, builds on `observable` and `parity` of `core/` and on `database`, and keeps the tables of the logs and their SQL in its own `storage/` folder. None of those can ever depend on logan. Nothing in the CI checks it yet: keep it in mind when a building block wants to log.

The device is the one exception with a rule of its own: it is read by the native code of fiber_services, in `fiber/services`, the one Flutter plugin of the repository. A service reads the device through the `daemon` getter of `ServiceImpl`. logan, analytika and the jobs declare what they need of it in an interface of their own (`LoganDeviceSource`, `AnalytikaDeviceSource`, `JobRequirements`), which fiber_services fills at `FiberServices.initialize()`, so nothing in `core/` or `database/` points back up to the services. `dart run bin/check_native_plugins.dart`, from `tool/ci`, fails when another package declares native code.

That one arrow is checked for every package: `dart run bin/check_layers.dart`, from `tool/ci`, fails when a package of `core/`, `database/` or `shared/` declares a package of `services/` or fiber_services. It also keeps json out of the app: the `@Json` models live in the services of a project, so fiber_app and the packages nested in it never declare `fiber_json`, and the typed JSON assets report a model that does not fit from the text of the exception its `fromJson` throws.

Inside fiber_app, `lib/src` holds one folder per family, like `packages/flutter/lib/src` of Flutter: `app`, `state`, `navigation`, `media`, `values`, `testing`, `tooling` and `flutter`, with `run_app.dart` beside them. `dart run bin/check_app_sources.dart`, from `tool/ci`, fails on any other folder or file there, on a folder deeper than three levels under `lib/src`, and on a runtime family that imports `tooling`, the code that only runs at build time.

fiber_services is grouped the same way: `service`, `device`, `jobs`, `preferences`, `testing` and `tooling`, with no file beside them. `dart run bin/check_services_sources.dart`, from `tool/ci`, checks it with the same three rules.

## CI and releases

The CI lives in `.github/workflows` and runs its logic from the Dart scripts in `tool/ci`. On a pull request, it tests each changed package and every package that depends on it: a change in `observable` also tests `fiber_services`, `example/services` and `example/app`. Each package is formatted, analyzed with `--fatal-infos` and tested with coverage, and its generated files must be up to date: the CI runs `fiber_services:build` in the services, and `fiber_app:build`, `strings` and `assets` in the app, then fails on any difference. The repository rules (the Fiber header, no comments in YAML, JSON and native files, no records, versions matching their CHANGELOG, native code in fiber_services alone, no `fiber_app` on the services side, no package of `services/` nor fiber_services in `core/`, `database/` or `shared/`, no json in the app, the sources of `fiber_app` and `fiber_services` kept by family) run locally with `dart run bin/check_all.dart` from `tool/ci`.

The CI runs on the Flutter version pinned in `.github/actions/setup-flutter/action.yml`. Its weekly run uses the latest stable release instead, to catch the next Flutter before it breaks anyone. `main` only changes through a pull request whose **CI result** passed, and only the maintainer merges: see [CONTRIBUTING.md](CONTRIBUTING.md).

To release, bump `fiber_app`, `fiber_services` and `fiber_cli` to the same version, with a matching section at the top of the three CHANGELOGs, and merge into `main`. `release.yaml` creates one tag, such as `v1.1.0`, and one GitHub Release for all three, then attaches the compiled `fiber` for Linux, macOS and Windows. `fiber create` writes projects on the tag of its own version, which is why it shares the version. Projects then move every `ref` to the new tag.

## FAQ

### Do I import fiber_app or fiber_services?

Services import `package:fiber_services/fiber_services.dart`. Views and providers import `package:fiber_app/fiber_app.dart` and `package:services/services.dart`.

### Where do `FiberServices`, `Services` and `context.navigator` come from?

`FiberServices` and `Services` are generated into `services/lib/gen/services.g.dart` by `dart run fiber_services:build`. `context.navigator` is generated into `app/lib/gen/app_routes.g.dart` by `dart run fiber_app:build`.

### Do I need to start logan or analytika myself?

No. `FiberServices.initialize()` starts them, and `runApp` of fiber_app starts the capture of the screens and makes every router report them.

### Can I use one package without Fiber?

Yes. Each package has its own README showing how to use it alone. Projects built on Fiber should stick to the two umbrella packages.
