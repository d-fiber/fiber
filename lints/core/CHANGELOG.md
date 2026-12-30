## 2.0.3

* fiber_services 13.0.0 is renamed `fiber_app_services`, and its `@Service` and `ServiceImpl` come from `fiber_core_services`. `fields_first` leaves alone the services of `fiber_core_services` too, as it does those of `fiber_services`: the services lints order their members. `import_through_umbrella` counts `fiber_app_services` among the umbrella packages and `fiber_core_services` among the inner ones.

## 2.0.2

* `check` and `fix` honour the `analyzer: exclude` globs of the package, as `dart analyze` does: a folder with its own `analysis_options.yaml`, as `test_fixes/`, or a package it holds, under an excluded glob, is no longer reported (its own excludes still apply inside a held package).
* `initialized_flag` accepts the static factory of the lifecycle guide, a static `initialize` that returns its own class or a `Future` of it: it asks it for no `isInitialized` and no longer says it returns a value. A static `initialize` that returns another type is still reported, and the message names both approved forms.

## 2.0.1

* `check` and `fix` make sure the analyzer plugins run before they trust an analysis. The analyzer builds one package for all the plugins of a context root, so two plugins built on versions of fiber_lint that do not agree, as fiber_lint `^2.0.0` next to a plugin that still depends on `^1.6.4`, leave that package unresolved: no plugin runs, `dart analyze` says nothing, and a package with findings looked clean. For each package whose analysis options turn on a plugin, itself or through an `include:`, an analysis server is now given a file that breaks a rule, held in its memory only, and the plugins must report it within two minutes. When they do not, or the server says a plugin failed, `check` and `fix` stop with the exit code 2 and the message "The analyzer plugins did not start in <package> (context root <package>): their fiber_lint constraints disagree?", followed by the reason the analyzer gave. Nothing is written to the package, so an interrupted check leaves nothing behind. From Dart 3.15 the analyzer only runs the plugins the user trusts: when it did not trust them, the message says so and points to `dart analyze --trust-plugins`, which the check never runs on its own.
* The README and the plugin say to list one plugin only, and why: listing fiber_lint next to a plugin that registers `commonLints` does not report each rule twice, as they said, but stops every plugin when their versions of fiber_lint disagree.

## 2.0.0

### Breaking changes

* The five rules of the naming guide, `no_watch_word`, `no_scoped_verb`, `root_selectors`, `initialized_flag` and `no_open_word`, are on as soon as the plugin is, as every other rule. They were opt-in.
  *Migration:* rename what they report, as the naming guide says. A package not ready for one turns it off under the `diagnostics:` of the plugin, as `root_selectors: false`; the `true` entries that turned them on can go.
* `no_open_word` reads every public function, method, static method and named constructor, a factory too, whose name holds `open`, on any class, mixin, enum, extension or extension type. It read only the `open` that sets an object up: a static method that builds its class, a function that builds a class with a teardown, a method next to `initialize`. What the user sees opening keeps the word: the members of a widget, a `State`, a `Route` or a `NavigatorObserver` of Flutter, those of a type whose name holds `route`, `router`, `navigation` or `navigator`, and a name whose words after `open` name something shown, as `openSettings`, `openPage`, `openThread` or `openInBrowser`. A private name, a test named `test_` and the members of a binding of `dart:ffi` stay too.
  *Migration:* name each one after what it does: `initialize` sets up, `connect` reaches a file or a socket, `start` begins a session or a run, `unseal` decrypts, `show` opens what the user sees.
* `import_through_umbrella` reads only the `dependencies` of a file of `lib`: its code ships without the `dev_dependencies`. A package that takes fiber_app for its tests alone, as fiber_provider_devtools, imports the inner packages by their name in `lib`; its tests are still read with the `dev_dependencies`.
  *Migration:* nothing to do; an import it reported in `lib` for an umbrella package of the `dev_dependencies` is no longer reported.
* `fix` exits with 1 when findings no quick fix covers are left, printed after the fixes, and with 2 when it could not run to the end: a target missing or out of the package, `dart analyze` failing or never giving the same diagnostics twice, a pass undone. It exited with 0 once the fixes were applied, whatever was left, and with 1 on a failure. `FixReport.remaining` holds the findings left.
  *Migration:* a script that runs `fix` and expects 0 reads 1 as "fixed, findings left" and 2 as the failure it read as 1; one that only fixes allows 1, as `dart run fiber_lint:fix || [ $? -eq 1 ]`.

### Features

* `dart run fiber_lint:check` reports the findings of a package, or of some of its files and folders, and changes nothing: an error, a warning or a diagnostic of a rule of the plugin, and with `--fatal-infos` any info. The diagnostics are read as the fix reads them, one context root at a time, each package the package holds from its own folder, and again until two runs in a row agree, so the check gives the same findings on every run. It exits with 0 when there is no finding, 1 when there are findings and 2 when it could not run to the end; `--format=json` prints them as one JSON object for a tool. `runCheckCommand` gives a plugin of its own its check command, and `LintChecker` and `Finding` are the API under it.
* `runFixCommand` and `runCheckCommand` take the package as `directory`, the current directory when it is left out.

### Rules

* `root_selectors` reads an operation, `Or` and a second operation as one operation: `getOrSave`, `getOrInsert` and `getOrCreate` on a cache are no longer reported.
* `initialized_flag` reads the packages that can give an `Observable`: fiber_observable, and those that depend on it or on an umbrella package that exports it, as fiber_app. A file of `lib` reads the `dependencies` only. An `initialize` written without a return type is read for the flag only, as `always_declare_return_types` asks for the type.
* `no_watch_word` and `no_open_word` leave alone a name that holds the name of the rule, as `NoWatchWord` and its tests.

## 1.6.9

* `import_through_umbrella` reports an import of a package inside Fiber only when the package depends directly, in its `pubspec.yaml`, on an umbrella package that exports it, read from the exports of the umbrella's library and of the files it exports. A package that depends on fiber_parity alone, with no umbrella to import through, imports it by its name without a report, and so does a package importing an analyzer plugin such as fiber_services_lints, which no umbrella exports.
* The quick fixes of `named_parameters_from_two` and `single_parameter_positional` rewrite the calls of a generic method made through a generic type, as `shape.transaction(tree, body: body)` of a `TreeShape<T>`: the arguments of such a call resolve to the parameters of the instantiated method, which the fixes did not recognize, so they rewrote the declaration and its overrides but not the call, and the fix command put the pass back.

## 1.6.8

* `parity_missing_prop` counts a field as given when a `props` above gives the value of a getter that the class overrides, and the override reads the field: `track` and `thumb` of a style whose `parts` reads them, while `ComposedStyle.props` writes `props.value(name: 'parts', value: parts)`. A field the getter does not read is still reported, and so are those it reads when the class's own `props` does not call `super.props`.

## 1.6.7

* `parity_missing_prop` counts the props that the mixins and the superclasses give through `super.props`: a field that overrides a getter a `props` above already writes, as `spacing` of a style that mixes in `HasSpacing`, is no longer reported when the class inherits its `props` or calls `super.props`. The chain stops at the first `props` that does not call `super.props`, and a class whose own `props` does not call it still owes those fields.
* `parity_unknown_prop` accepts an abstract getter of the class or of a supertype, as `parts` of a style made of parts: the class leaves its value to its subclasses. A getter with a body or a computation is still reported, and so is an abstract getter given under another name.
* The quick fixes of `named_parameters_from_two` and `single_parameter_positional` are no longer offered on a redirecting factory, as `factory Fill.linear(Color from, Color to) = LinearFill;`, or on a constructor such a factory redirects to: both take the same parameters, so rewriting one alone broke the redirect. A constructor that redirects with `: this(...)` is still fixed with its call.
* Those quick fixes never edit a generated file: when one would need an edit, as a call in a `.g.dart` part, the fix is not offered.
* `fix` reads diagnostics it can trust. `dart analyze` may stop before the analyzer plugins sent all their diagnostics when it analyzes more than one context root, as with a package that holds its `example/` package, so the fix used to see a part of them, or none. A package that holds another one is now analyzed folder by folder, one context root each, then each package it holds is analyzed the same way from its own folder, so the fix still covers the same files. The analysis of each package is made again until two in a row agree, and the fix fails with a clear message when five do not.
* `import_through_umbrella` counts fiber_web_app and fiber_web_services among the packages a project imports directly, next to fiber_app and fiber_services, and fiber_web_app_lints among the inner packages, next to the other analyzer plugins.

## 1.6.6

* `import_through_umbrella` leaves alone the files of fiber_app_spec, listed in `fiberUmbrellaPackages`, which now holds the packages a project may import directly: the umbrella packages and the spec that fiber_app, Forge and the command line share. Its files import the inner packages, such as fiber_parity, without a report, and a project that imports it is never reported.

## 1.6.5

* `guard_on_one_line` leaves alone the `else if` of another `if`, as in `if (field is String) { kind = text; } else if (field is! int) { return refused; }`. `dart format` writes an unbraced branch of an `if` chain over two lines, so its quick fix used to turn such a block into a guard split over two lines, with no braces left. An `if` with an `else` already kept its block.

## 1.6.4

* `import_through_umbrella` lists every package that fiber_app and fiber_services depend on, directly or through each other, and the parts that pair with them: it adds fiber_chrono, fiber_app_chrono, fiber_services_chrono, fiber_blackbox, fiber_app_blackbox and fiber_services_blackbox. Their files import the other inner packages without a report, and a project that imports one of them is reported.
* `import_through_umbrella` leaves alone the files of the umbrella packages, fiber_app and fiber_services, and of their `example/` package, listed in the new `fiberUmbrellaPackages`: an umbrella package brings the inner packages, sets them up and exports them. A project that imports an umbrella package is never reported.

## 1.6.3

* `import_through_umbrella` counts fiber_app_lints and fiber_services_lints as packages inside Fiber: they are the analyzer plugins of the umbrella packages, built on fiber_lint, so their files import `package:fiber_lint` without a report. A project that imports either of them is still reported.

## 1.6.2

* `use_log` leaves alone the files of fiber_log itself, read from the nearest `pubspec.yaml`: its console sink writes the logs to the console, and it reports the failures of the logs with `log` of `dart:developer`, which cannot go through the logs without calling them again. The example package of fiber_log is still read.

## 1.6.1

* `no_scoped_verb` leaves alone the members that mirror a collection of `dart:core` on a class named after it with `OrNull` or `Nullable` after the name, as `ObservableStringOrNull.replaceAll`, as it already did on `ObservableString`.

## 1.6.0

* Adds five opt-in rules, the rules of the naming guide, off until a package turns them on under the `diagnostics:` of the plugin in its `analysis_options.yaml`:
  * `no_watch_word` reports a declared name that holds the word `watch`, as `watchAll` or `ResourceWatcher`: a stream is named `stream`, a callback subscription `follow`, a `Stopwatch` `stopwatch`. It leaves alone `Stopwatch`, `swatch`, `ColorSwatch` and `CloudWatch`, the uses of names declared elsewhere, overrides, Pigeon inputs and the fields of `@Json` and `@Table` models, and reads the generated files, unlike the other rules.
  * `no_scoped_verb` reports a method or a top-level function whose name holds its scope, as `deleteAll`, `findById` or `countInState`. It leaves alone overrides, the members that mirror the collections of `dart:core` (`addAll`, `insertAll`, `replaceAll`, `putIfAbsent`...), the words of a query language (`groupBy`, `orderByKey`...) and the `test_` methods.
  * `root_selectors` reports, on a DAO, a store, a storage, a repository, a cache, entries, a book or a selection, a `find` or `lookup`, an operation whose name holds the selection, as `deleteRun`, unless it takes two named parameters or more, and a stream of a state not named `stream`; and on every class that declares `initialize`, a `close`, which is named `dispose`.
  * `initialized_flag` reports an `initialize` whose class has no `Observable<bool> isInitialized`, or that returns a value.
  * `no_open_word` reports the `open` that sets an object up, and only it: a static method that returns its class, a top-level function that returns a class of the package with `close` or `dispose`, a method next to `initialize`, and an `isOpen` or `isOpened` flag on a class with `initialize`. `RouteNavigation.open(location)`, `Permissions.openSettings()`, `openRead`, `openWrite` and `OpenId` stay.
* `import_through_umbrella` leaves alone the files of a package inside Fiber, and of its `example/` package: such a package builds on the others, and its tests and its example import it by its name, as `package:fiber_observable/fiber_observable.dart` in the tests of fiber_observable.
* The quick fix of the parity rules writes the calls of fiber_parity 3, `props.value(name: 'id', value: id)`, and the form of fiber_parity 2, `props.value('id', id)`, in a package whose fiber_parity still takes the name and the value in order: it reads the parameters of `ParityProps.value` of the package. `parity_missing_prop` and `parity_unknown_prop` read both forms; their messages and documentation show the form of fiber_parity 3.
* The example lists the opt-in rules with `(opt-in)`.

## 1.5.0

* The rules leave alone every file that a generator writes: the files named as the usual generators name them (`.g.dart`, `.freezed.dart`, `.mocks.dart`, `.gr.dart`, `.config.dart` and the `.pb*.dart` files of protobuf) and any file whose comments at its top say it is generated code, as `// GENERATED CODE - DO NOT MODIFY BY HAND`.
* The fix command no longer hides a failure of `dart format`: `FixReport.formatFailure` gives why it failed, and the command writes it on stderr. The fixes are kept.
* The fix command reads the report of `dart analyze` from its own line, so a warning printed before it, even one with a brace, no longer makes the run fail.
* `boolean_name_is` suggests no new name for a name with a `$` or an underscore inside, as `is_enabled`, which no name with `is` first would make well named: the editor rename is not offered, and the message asks for a name in camel case.
* The documentation of `use_log` says that `stdout`, `stderr` and `Zone.print` are left alone, and when a file out of any package counts as a tool.

## 1.4.0

* Adds what the rules of a plugin are built on, exported by the new library `package:fiber_lint/rule_kit.dart`: `CodeRule`, a rule named after the one code it reports, and `RuleVisitor`, the visitor that holds the rule and the file it checks; the quick fixes `AutomaticFix`, `SingleLocationFix` and `AcrossFilesFix`, which take their kind once, with `FileEdits` for a fix that only says what it changes in its file as `Insertion`, `Deletion` and `Replacement` edits, and `PackageFiles` for a fix that also edits the other files of the package.
* Adds the reading both plugins shared as copies: `RawLogCall`, a log written as a free text, `TextName`, a name written as text in an annotation, and `WriteNameInSnakeCase`, its quick fix; with `LibraryCache`, a value a rule reads once per library, and `isAnnotatedWithAny`, the names of the annotations of an element.
* The quick fixes of `named_parameters_from_two` and `single_parameter_positional` share how they follow a function through its overrides and its calls.
* The rules and quick fixes of fiber_lint are built on them; what they report and fix is unchanged.

## 1.3.0

* Reports with `no_fiber_ignore` the ignores of the `fiber_lint` plugin itself, as `// ignore: fiber_lint/prefer_arrow_body`: a Fiber plugin is one whose name starts with `fiber` and ends with `_lint` or `_lints`.
* The fix command refuses a target out of the package, as `..` or an absolute path elsewhere, with the new `CommonLintsErrorCode.targetOutsidePackage`, and never writes a file whose real path, its links resolved, is out of the package.
* The fix command no longer crashes on a file it cannot write: the files of that pass are put back and it fails with `CommonLintsErrorCode.writeFailed`. When the quick fixes of a pass give the package new compile errors, the files of that pass are put back too, and it fails with `CommonLintsErrorCode.fixBrokeCode`.
* The quick fix of `named_parameters_from_two` is no longer offered for a private parameter or the wildcard `_`, which a named parameter cannot be, nor, with the one of `single_parameter_positional`, for a function that a file of the package tears off.
* Leaves alone with `prefer_map_over_collection_for` a loop whose variable declares a type the elements do not have, as `for (final String name in values)` over a `List<dynamic>`, and writes the type argument of `map` with the prefix of its import.
* The quick fix of `extension_name_suffix` renames the uses of the extension in every file of the package, part files included, and is not offered when the new name is already taken.
* The quick fix of the parity rules calls `super.props(props)` when a superclass declares a private field in another library, and reads a field named as the parameter of `props` with `this.`.
* `prefer_arrow_body` turns a block that only evaluates an expression into `=>` only when the function returns `void`, `Future<void>` or `FutureOr<void>`, or when the value is void: a function returning `dynamic`, a nullable type or a type parameter would return the value where the block returned `null`.
* The editor rename of `boolean_name_is` is not offered when the new name already names something in the file, the class or the library.
* `single_value_holder` leaves alone the generated parts, and a class whose final field is built for each object, as `final Map<String, int> entries = {};`.
* `guard_on_one_line` leaves alone a guard with a comment before its block, which its fix would drop.
* `named_parameters_from_two` and `single_parameter_positional` read the tear-offs and the redirecting factories of a library once, so their time grows with the size of the library rather than with its square.

## 1.2.10

* Leaves alone with `single_parameter_positional` the methods of an `@Analytics` group of fiber_services_analytika, as it does those of a `@Log` group: the generated code takes each field of the event by name, so `@Track() void succeeded({required int amountCents});` keeps its named parameter.

## 1.2.9

* No longer reads with `boolean_name_is` the words of a domain that start like a negation as one: `isUnread`, `isUndo`, `isUnit`, `isUnique`, `isUniversal`, `isUnion`, `isUniform` and `isUnicode` say what holds, so they are well named, and `unread` becomes `isUnread`. The negations such as `isUnknown` or `isUnsaved` are still reported, with their affirmative.

## 1.2.8

* The fix command no longer applies in the same pass two fixes that write a member of the same name at the same place, such as two helpers `keepState` at the end of one extension: the second one waits for the next pass, which sees the first one and picks another name, so the file never declares the name twice.

## 1.2.7

* Leaves alone with `fields_first` the services of `fiber_web_services`, the services side of the web projects, as it does those of `fiber_services`: `service_impl_member_order` of `fiber_services_lints` orders their members.

## 1.2.6

* Follows fiber_log 2.0.0, whose annotation of a group of log messages is now `@Log`: `single_parameter_positional` leaves alone the methods of a `@Log` class, and still those of a `@LogMessages` class of fiber_log 1, and `use_log` names the `@Log` groups in its message.

## 1.2.5

* Reports with `named_parameters_from_two` every function with two parameters or more of which one is positional, as `void insert(String task, {required int index})`, and no longer only those with two positional ones. Its message counts them: `'insert' takes 2 parameters, 1 of them positional.`
* Adds the quick fix of `named_parameters_from_two`: it writes the positional parameters named, `required` when they were required, with the overrides and the `super.` parameters that follow them, and labels their arguments in every call of the package. It is not offered when an override gives a parameter another name.
* Writes the function of the fix of `prefer_map_over_collection_for` without a type on its parameter, `(name) => name.length`, as `avoid_types_on_closure_parameters` asks, even when the variable of the `for` had one.
* Leaves alone with `prefer_arrow_body` a `listenTo` method that cancels its subscription, resets it and listens again in three statements: only a block of one statement becomes an arrow.

## 1.2.4

* Leaves alone with `named_parameters_from_two` the constructor of a `@Service` class, which the builder of fiber_services calls with the dependencies in order.
* Writes in the correction of `named_parameters_from_two` and of `single_parameter_positional` the function reported, with its parameters named or positional, as `move({required String task, int index = 0})` or `close(bool isForced)`, rather than the same example every time.
* Keeps reporting with `boolean_name_is` a boolean preference, `PreferenceBoolean` or `PreferenceBooleanOrNull`, named without `is`: `_autoSync` becomes `_isAutoSyncOn`, as any boolean that changes.

## 1.2.3

* Applies in one pass of the fix command the quick fixes that each write a member at the same place, such as several methods at the end of the same extension, one after the other, in the order of the fixes. Before, only one of them was applied per pass, and a file with more than ten of them needed the command again. Two insertions at the top level at the same place, such as two new classes, still wait for the next pass.
* Keeps passing over the package until a pass applies nothing, up to 100 passes.

## 1.2.2

* Leaves alone with `single_parameter_positional` a constructor that a factory redirects to without a name, as `= _RichSubtitle;`, whose parameters follow those of the factory: the quick fix broke the redirection.
* Writes with the quick fix of `prefer_map_over_collection_for` the function itself for a constructor, as `.map(Box.new)` or `.map(Box.named)`, and for a generic function, as `unnecessary_lambdas` asks, so that the fix leaves nothing for that lint to report.
* Suggests no name with `boolean_name_is` for a boolean that starts with a modal, as `canRetry` or `hasError`, rather than `isCanRetry`: its message asks for another name with `is`, as `isRetryAllowed`.
* Asks with `use_log` for a message of a `@LogMessages` group only, as `log.tasks.saved()`, in an app and in a service alike, rather than a free text with `log.info`.

## 1.2.1

* Leaves alone with `single_parameter_positional` the methods of a `@LogMessages` class, whose generated code takes each value by name, and the functions of a Pigeon file, which describe a native API.

## 1.2.0

* Reports with `prefer_map_over_collection_for` a list or a set literal whose only element is `for (final x in iterable) value`, with no `if`, spread, nested `for` or `await`: it is written `iterable.map((x) => value).toList()`, or `.toSet()`. The quick fix writes the `map`, with the type argument of the literal only when the values would give another type, and gives the function itself, as `.map(twice)`, when the body only calls it on the element and naming it cannot change the call.

## 1.1.0

* Reports with `single_parameter_positional` a function, a method or a constructor whose only parameter is a required named one, as `close({required bool isForced})`: it is written `close(bool isForced)`. An optional named parameter, as `{bool isForced = false}` or `{bool? isForced}`, stays named. Overrides, `super.` parameters, operators, setters, `external` functions, redirecting factories and the constructors they redirect to, functions passed as a value, and the constructors of `@Table`, `@DatabaseView` and `@NavigatorView` classes are left alone. The quick fix writes the parameter positional, with the overrides and the `super.` parameters that follow it, and removes the label of every call in the package.
* Reports with `no_records` a record, which has no name, so that a value made of several values is a dedicated model, a final class with named fields: a record type (a return, a parameter, a field, a variable, a type argument or a `typedef`), a record literal, a record pattern, the use of a `typedef` of another package that names a record, and a call or a getter of another package whose declaration holds one, as `tasks.indexed`. A record inside another one is reported once, and the generated `*.g.dart` files are left alone. The rule has no quick fix.
* Applies with the fix command the edits a quick fix makes in other files of the package than the one of its diagnostic, so that the package still compiles after each pass.

## 1.0.2

* Requires `analysis_server_plugin` 0.3.27, `analyzer` 14.8.0, `analyzer_plugin` 0.14.21 and `meta` 1.19.0 or later, their latest versions.

## 1.0.1

* Adds the analyzer plugin of the package, in `lib/main.dart`: a package turns it on with `fiber_lint` under `plugins:` of its `analysis_options.yaml`, and gets the default rules without writing a plugin of its own.
* Adds the `fix` command, `dart run fiber_lint:fix`, which applies the quick fixes of the default rules to a package or to some of its files.
* Reports with `import_through_umbrella` the imports of `fiber_analytika`, `fiber_app_analytika`, `fiber_services_analytika`, `fiber_network_media`, `fiber_app_network_media` and `fiber_services_network_media`, the names these packages have on pub.dev, in place of their former names.
* Writes the correction of `import_through_umbrella` without naming an umbrella package: it asks for the umbrella package of the project.

## 1.0.0

* Adds `Lint`, a rule and its quick fixes registered together, with `isOptIn` for a rule that stays off until `diagnostics:` of the plugin turns it on, and `FixFactory`, the constructor of a quick fix.
* Adds `registerLints` on `PluginRegistry`, through `LintRegistryExtension`, which registers whole lists of `Lint` in a plugin.
* Adds `commonLints`, the default rules, which a plugin registers next to its own.
* Adds `runFixCommand`, `LintFixer` and `FixReport` in `package:fiber_lint/fixer.dart`, the engine of the fix command of a plugin, which applies the quick fixes of the rules to a whole package or to some of its files, adds every `const` the code can take with `dart fix`, then formats the files changed.
* Adds `CommonLintsException` and `CommonLintsErrorCode`, thrown by the fix when `dart analyze` fails (`analysisFailed`), a file to fix does not exist (`targetNotFound`) or `dart fix` fails (`dartFixFailed`).
* Reports with `prefer_arrow_body` a function, a method or a callback whose block does only one thing, with a quick fix that writes the body with `=>`. A block with a comment and a body that returns a Flutter widget are left alone.
* Reports with `named_parameters_from_two` a function with two positional parameters or more. Overrides, operators, `external` functions and functions that Dart calls itself, such as a `Comparator`, keep their positional parameters.
* Reports with `positional_callback_parameters` a named parameter in a `Function` type, a function `typedef` or a function-typed parameter.
* Reports with `unused_callback_parameter` a callback parameter that is never read and not named `_`, with a quick fix that renames it `_`.
* Reports with `extension_name_suffix` a public extension whose name does not end with `Extension`, with a quick fix that renames it and its uses in the same file.
* Reports with `boolean_name_is` a boolean not named with `is` in the affirmative, as `isEnabled`: a field, a variable, a getter or a parameter of type `bool`, or one that holds a boolean that changes, as `Observable<bool>`, `Observable<bool?>`, `ObservableBoolean`, `PreferenceBoolean`, `ValueNotifier<bool>` or `Stream<bool>`. A negative name, as `isNotReady` or `isDisabled`, is reported too, `isNotEmpty` aside. Overrides, `external` members, setter and closure parameters, Pigeon files and the fields of `@Json`, `@Table`, `@DatabaseView` and `@Job` classes are left alone. The quick fix of the editor puts `is` first in the declaration and its uses in the same file.
* Reports with `fields_first` a field below a constructor or a method, with a quick fix that moves the fields up with their comments. A service, marked `@Service()` or extending `ServiceImpl`, is left to the rule that orders its members.
* Reports with `guard_on_one_line` an `if` whose block only holds a `return`, a `continue` or a `break` and that holds within 120 columns, with a quick fix that writes it on one line.
* Reports with `no_blank_line_between_fields` a blank line between two fields of a class or two values of an enum that no comment sets apart, with a quick fix that removes it.
* Reports with `single_value_holder` an enum with one value, or a class that only holds one constant.
* Reports with `parity_missing_prop` a field of a `Parity` class that its `props` leaves out, and with `parity_unknown_prop` a prop that is not a field, is given twice, is under another name or is marked `@ParityIgnore()`. Both offer a quick fix that writes `props` again from the fields.
* Reports with `use_log` a call or a tear-off of `print`, `log` of `dart:developer`, `debugPrint`, `debugPrintSynchronously` and `debugPrintThrottled`, outside the `bin/` and `tool/` folders of a package.
* Reports with `import_through_umbrella` an import or an export, conditional ones included, of a package inside Fiber that a project reaches through its umbrella packages.
* Reports with `no_fiber_ignore` an `// ignore:` or `// ignore_for_file:` comment that silences a Fiber rule or `type=lint`, with a quick fix that removes the code from the comment.
* Skips the generated `*.g.dart` files in every rule.
* Writes `guard_on_one_line` for a page width of 120 columns, the width `dart format` uses in a Fiber project.
