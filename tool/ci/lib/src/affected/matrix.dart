// Copyright (C) 2026 Fiber
//
// All rights reserved. This script, including its code and logic, is the
// exclusive property of Fiber. Redistribution, reproduction,
// or modification of any part of this script is strictly prohibited
// without prior written permission from Fiber.
//
// Conditions of use:
// - The code may not be copied, duplicated, or used, in whole or in part,
//   for any purpose without explicit authorization.
// - Redistribution of this code, with or without modification, is not
//   permitted unless expressly agreed upon by Fiber.
// - The name "Fiber" and any associated branding, logos, or
//   trademarks may not be used to endorse or promote derived products
//   or services without prior written approval.
//
// Disclaimer:
// THIS SCRIPT AND ITS CODE ARE PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE, OR NON-INFRINGEMENT. IN NO EVENT SHALL
// Fiber BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING BUT NOT LIMITED TO LOSS OF USE,
// DATA, PROFITS, OR BUSINESS INTERRUPTION) ARISING OUT OF OR RELATED TO THE USE
// OR INABILITY TO USE THIS SCRIPT, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// Unauthorized copying or reproduction of this script, in whole or in part,
// is a violation of applicable intellectual property laws and will result
// in legal action.

import 'package:caleb_ci/src/affected/affected_packages.dart';
import 'package:caleb_ci/src/affected/package_overrides.dart';
import 'package:caleb_ci/src/workspace/pubspec.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:path/path.dart' as p;

/// The umbrella packages of the repository, whose libraries for tests
/// export `flutter_test`.
///
/// A package that depends on one of them, such as the services package or
/// the app of a Fiber project, needs the Flutter SDK and tests with
/// `flutter test`, even when its own pubspec lists neither `flutter` nor
/// `flutter_test`.
const List<String> umbrellaPackages = <String>['fiber_app', 'fiber_services'];

/// Whether [pubspec] depends on one of the [umbrellaPackages].
bool _dependsOnUmbrella(Pubspec pubspec) => umbrellaPackages.any(pubspec.dependsOn);

/// The SDK a package needs: the commands of the job depend on it.
enum PackageKind {
  /// A pure Dart package, fetched with `dart pub get`.
  dart('dart'),

  /// A package that depends on the Flutter SDK, fetched with `flutter pub get`.
  flutter('flutter');

  /// The value written in the matrix.
  final String value;

  const PackageKind(this.value);

  /// The kind of the package of [pubspec].
  static PackageKind of(Pubspec pubspec) =>
      pubspec.isFlutterUsed || _dependsOnUmbrella(pubspec) ? PackageKind.flutter : PackageKind.dart;
}

/// The command that runs the tests of a package.
enum TestRunner {
  /// `dart test`, for a pure Dart package.
  dart('dart'),

  /// `flutter test`, for a package that depends on the Flutter SDK.
  flutter('flutter'),

  /// No test to run: the package has no `*_test.dart` file in `test/`.
  none('none');

  /// The value written in the matrix.
  final String value;

  const TestRunner(this.value);

  /// The runner of the package of [pubspec], whose files are [files].
  ///
  /// A package that depends on the Flutter SDK runs `flutter test`, even
  /// when its tests use `package:test` only: `dart test` cannot load
  /// `dart:ui`, which any library importing Flutter reaches. A package that
  /// depends on one of the [umbrellaPackages] runs `flutter test` too, since
  /// their libraries for tests export `flutter_test`.
  static TestRunner of({required Pubspec pubspec, required Set<String> files}) {
    final prefix = '${pubspec.directory}/test/';
    final isTested = files.any((file) => file.startsWith(prefix) && file.endsWith('_test.dart'));
    if (!isTested) return TestRunner.none;
    if (PackageKind.of(pubspec) == PackageKind.flutter) {
      return TestRunner.flutter;
    }
    return TestRunner.dart;
  }
}

/// The generator whose output a package or its example commits.
enum CodeGenerator {
  /// The builders `fiber_app` applies, run with `dart run fiber_app:build`,
  /// then the strings and the assets when the project has them.
  fiberApp('fiber_app'),

  /// The builders `fiber_services` applies, run with
  /// `dart run fiber_services:build`.
  fiberServices('fiber_services'),

  /// `build_runner`, listed by an example: the CI regenerates the files and
  /// fails if git sees a difference.
  buildRunner('build_runner'),

  /// No generator to check.
  none('none');

  /// The value written in the matrix.
  final String value;

  /// The CSV files of the strings a project may hold, relative to its
  /// folder: the place of the CSV in a Fiber app, then the one of the
  /// examples of `fiber_app` that are not laid out as an app.
  static const List<String> stringsFiles = <String>['lib/src/common/strings/strings.csv', 'assets/strings.csv'];

  /// The accessors of the assets of a Fiber app, relative to its folder.
  static const String assetsFile = 'lib/gen/app/assets.g.dart';

  const CodeGenerator(this.value);

  /// The generator of the project of [pubspec], which is the example of a
  /// package when [isExample] is true.
  ///
  /// `fiber_app:build` runs every builder of the project, those of
  /// `fiber_services` included, so it wins over `fiber_services:build`.
  /// A package that lists `build_runner` is a builder or a tool rather
  /// than a project that commits generated files, so only an example
  /// counts it.
  static CodeGenerator of({required Pubspec pubspec, required bool isExample}) {
    if (pubspec.dependsOn('fiber_app')) return CodeGenerator.fiberApp;
    if (pubspec.dependsOn('fiber_services')) return CodeGenerator.fiberServices;
    if (isExample && pubspec.dependsOn('build_runner')) {
      return CodeGenerator.buildRunner;
    }
    return CodeGenerator.none;
  }

  /// The commands that write the generated files of the project in
  /// [directory], relative to the repository root, whose files are [files].
  List<String> commandsFor({required String directory, required Set<String> files}) => switch (this) {
    CodeGenerator.fiberApp => <String>[
      'dart run fiber_app:build',
      for (final strings in stringsFiles)
        if (files.contains('$directory/$strings')) 'dart run fiber_app:strings $strings',
      if (files.contains('$directory/$assetsFile')) 'dart run fiber_app:assets',
    ],
    CodeGenerator.fiberServices => const <String>['dart run fiber_services:build'],
    CodeGenerator.buildRunner => const <String>['dart run build_runner build'],
    CodeGenerator.none => const <String>[],
  };
}

/// The generated files a package job checks: where it runs the generator,
/// and the commands that write them.
final class CodeGeneration {
  /// No generated file to check.
  static const CodeGeneration none = CodeGeneration(generator: CodeGenerator.none, folder: '', commands: <String>[]);

  /// The generator, [CodeGenerator.none] when there is nothing to check.
  final CodeGenerator generator;

  /// The folder the commands run in, relative to the package: `.` for the
  /// package itself, `example` for its example, empty for none.
  final String folder;

  /// The commands that write the generated files, in order.
  final List<String> commands;

  /// A check of [generator] in [folder], running [commands].
  const CodeGeneration({required this.generator, required this.folder, required this.commands});

  /// The generation of [package], whose files are [files] (every file of
  /// the repository).
  ///
  /// The package itself is checked first, then its example, and the first
  /// one that has a generator is the one checked.
  factory CodeGeneration.of({required Package package, required Set<String> files}) {
    final generator = CodeGenerator.of(pubspec: package.pubspec, isExample: false);
    if (generator != CodeGenerator.none) {
      return CodeGeneration(
        generator: generator,
        folder: '.',
        commands: generator.commandsFor(directory: package.path, files: files),
      );
    }
    final example = package.example;
    if (example == null) return none;
    final exampleGenerator = CodeGenerator.of(pubspec: example, isExample: true);
    if (exampleGenerator == CodeGenerator.none) return none;
    return CodeGeneration(
      generator: exampleGenerator,
      folder: 'example',
      commands: exampleGenerator.commandsFor(directory: example.directory, files: files),
    );
  }
}

/// One job of the package matrix of GitHub Actions.
///
/// Its fields become `matrix.<field>` in the workflow, so the workflow decides
/// each step from them, without knowing the packages by name.
final class MatrixEntry {
  static const List<String> _dartFolders = <String>['lib', 'test', 'bin', 'tool', 'integration_test'];

  /// The name of the package.
  final String name;

  /// The directory of the package, relative to the repository root.
  final String path;

  /// The SDK of the package.
  final PackageKind kind;

  /// Why the package is tested, in words.
  final String reason;

  /// The command that runs its tests.
  final TestRunner testRunner;

  /// The folders of the package itself that the analyzer checks, relative to
  /// [path]; the example is analyzed on its own.
  ///
  /// It is `.`, the whole package, when no other project is nested in it:
  /// `dart analyze` given a folder below the root of a package reports none
  /// of the rules of the analyzer plugins, such as those `fiber_app_lints`
  /// gives an app. A package that holds other projects, such as its example
  /// or its own lints, keeps its Dart folders, so it does not analyze them
  /// before they are fetched; none of these turns on a plugin.
  final List<String> analyzePaths;

  /// The folders checked by `dart format`, relative to [path], those of the
  /// example included.
  final List<String> formatPaths;

  /// The steps its pubspec cannot tell.
  final PackageOverride override;

  /// Whether the package is a Flutter plugin with native code.
  final bool isNative;

  /// Whether the package or its example downloads sqlite3mc in its tests.
  final bool isSqlite3mc;

  /// The SDK of the example, or null when the package has none.
  final PackageKind? exampleKind;

  /// The projects nested in the example, relative to it, such as the small
  /// apps of the example of `fiber_app`.
  ///
  /// The analysis of the example reaches their files, so their dependencies
  /// are fetched first, with the SDK of the example: without them, their
  /// imports of their own package do not resolve on a fresh checkout.
  final List<String> exampleProjects;

  /// The command that runs the tests of the example.
  final TestRunner exampleTestRunner;

  /// The generated files the CI checks in the package or its example.
  final CodeGeneration codeGeneration;

  /// An entry with every field given.
  const MatrixEntry({
    required this.name,
    required this.path,
    required this.kind,
    required this.reason,
    required this.testRunner,
    required this.analyzePaths,
    required this.formatPaths,
    required this.override,
    required this.isNative,
    required this.isSqlite3mc,
    required this.exampleKind,
    required this.exampleProjects,
    required this.exampleTestRunner,
    required this.codeGeneration,
  });

  /// The entry of [affected], whose files are [files] (every file of the
  /// repository).
  factory MatrixEntry.of({required AffectedPackage affected, required Set<String> files}) {
    final package = affected.package;
    final example = package.example;
    final packageFolders = <String>[
      for (final folder in _dartFolders)
        if (_hasDartFile(files: files, prefix: '${package.path}/$folder/')) folder,
    ];
    final exampleFolders = <String>[
      if (example != null)
        for (final folder in _dartFolders)
          if (_hasDartFile(files: files, prefix: '${example.directory}/$folder/')) 'example/$folder',
    ];
    return MatrixEntry(
      name: package.name,
      path: package.path,
      kind: PackageKind.of(package.pubspec),
      reason: affected.description,
      testRunner: TestRunner.of(pubspec: package.pubspec, files: files),
      analyzePaths: packageFolders.isEmpty || _projectsIn(files: files, folder: package.path).isNotEmpty
          ? packageFolders
          : const <String>['.'],
      formatPaths: <String>[...packageFolders, ...exampleFolders],
      override: packageOverrides[package.name] ?? const PackageOverride(),
      isNative: package.pubspec.isPlugin,
      isSqlite3mc: package.pubspec.isSqlite3mcUsed || (example?.isSqlite3mcUsed ?? false),
      exampleKind: example == null ? null : PackageKind.of(example),
      exampleProjects: example == null ? const <String>[] : _projectsIn(files: files, folder: example.directory),
      exampleTestRunner: example == null ? TestRunner.none : TestRunner.of(pubspec: example, files: files),
      codeGeneration: CodeGeneration.of(package: package, files: files),
    );
  }

  /// The entry as the JSON object GitHub Actions reads.
  Map<String, Object> toJson() => <String, Object>{
    'name': name,
    'path': path,
    'kind': kind.value,
    'reason': reason,
    'test_runner': testRunner.value,
    'test_arguments': override.testArguments,
    'browser_tests': override.browserTests,
    'devtools_package': override.devtoolsPackage,
    'analyze_paths': analyzePaths.join(' '),
    'format_paths': formatPaths.join(' '),
    'native': isNative,
    'sqlite3mc': isSqlite3mc,
    'has_example': exampleKind != null,
    'example_kind': exampleKind?.value ?? '',
    'example_projects': exampleProjects.join(' '),
    'example_test_runner': exampleTestRunner.value,
    'example_analysis': override.expectedExampleDiagnostics.isEmpty ? 'strict' : 'showcase',
    'expected_diagnostics': override.expectedExampleDiagnostics.join(' '),
    'codegen': codeGeneration.generator.value,
    'codegen_path': codeGeneration.folder,
    'codegen_commands': codeGeneration.commands.join('\n'),
  };

  static bool _hasDartFile({required Set<String> files, required String prefix}) =>
      files.any((file) => file.startsWith(prefix) && file.endsWith('.dart'));

  /// The folders below [folder] that hold a `pubspec.yaml`, relative to
  /// [folder], sorted.
  static List<String> _projectsIn({required Set<String> files, required String folder}) {
    final prefix = '$folder/';
    return <String>[
      for (final file in files)
        if (file.startsWith(prefix) && p.posix.basename(file) == 'pubspec.yaml' && p.posix.dirname(file) != folder)
          p.posix.dirname(file).substring(prefix.length),
    ]..sort();
  }
}

/// A platform a Flutter plugin builds its native code for.
enum NativePlatform {
  /// Android, built as a debug APK on Linux.
  android(id: 'android', runner: 'ubuntu-latest'),

  /// iOS, built without code signing on macOS.
  ios(id: 'ios', runner: 'macos-latest'),

  /// macOS desktop.
  macos(id: 'macos', runner: 'macos-latest'),

  /// Windows desktop.
  windows(id: 'windows', runner: 'windows-latest'),

  /// Linux desktop, built with GTK.
  linux(id: 'linux', runner: 'ubuntu-latest');

  /// The name of the platform in a pubspec and in `flutter build`.
  final String id;

  /// The GitHub-hosted runner that builds it.
  final String runner;

  const NativePlatform({required this.id, required this.runner});

  /// Whether the platform is a desktop, where the integration tests run.
  bool get isDesktop => this == NativePlatform.macos || this == NativePlatform.windows || this == NativePlatform.linux;

  /// The platform named [id], or null when the CI does not build it.
  static NativePlatform? fromId(String id) {
    for (final platform in values) {
      if (platform.id == id) return platform;
    }
    return null;
  }
}

/// One job of the native matrix: a plugin built for one platform.
final class NativeEntry {
  /// The plugin.
  final Package package;

  /// The platform it is built for.
  final NativePlatform platform;

  /// Whether the plugin has native unit tests for this platform: Kotlin tests
  /// in `android/src/test`, or C++ tests in a `test` folder of `linux` and
  /// `windows`, such as `linux/daemon/test`.
  final bool isUnitTested;

  /// Whether the example has `integration_test/`, run on the desktops.
  final bool isIntegrationTested;

  /// The build of [package] for [platform].
  const NativeEntry({
    required this.package,
    required this.platform,
    required this.isUnitTested,
    required this.isIntegrationTested,
  });

  /// The native jobs of [affected]: every platform of every plugin that is
  /// tested for a reason other than its documentation, and whose example has
  /// the folder of that platform.
  static List<NativeEntry> of({required List<AffectedPackage> affected, required Set<String> files}) {
    final entries = <NativeEntry>[];
    for (final item in affected) {
      final package = item.package;
      final example = package.example;
      if (!package.pubspec.isPlugin || example == null || item.reason == AffectedReason.documentation) {
        continue;
      }
      for (final id in package.pubspec.pluginPlatforms) {
        final platform = NativePlatform.fromId(id);
        if (platform == null || !_hasFile(files: files, prefix: '${example.directory}/${platform.id}/')) {
          continue;
        }
        entries.add(
          NativeEntry(
            package: package,
            platform: platform,
            isUnitTested:
                platform != NativePlatform.ios &&
                platform != NativePlatform.macos &&
                _hasTestFolder(files: files, folder: '${package.path}/${platform.id}/'),
            isIntegrationTested:
                platform.isDesktop && _hasFile(files: files, prefix: '${example.directory}/integration_test/'),
          ),
        );
      }
    }
    return entries;
  }

  /// The entry as the JSON object GitHub Actions reads.
  Map<String, Object> toJson() => <String, Object>{
    'name': package.name,
    'path': package.path,
    'example_path': package.example!.directory,
    'platform': platform.id,
    'os': platform.runner,
    'unit_tests': isUnitTested,
    'integration_tests': isIntegrationTested,
  };

  static bool _hasFile({required Set<String> files, required String prefix}) =>
      files.any((file) => file.startsWith(prefix));

  /// Whether one of [files] sits in a `test` folder somewhere below
  /// [folder]: `android/src/test/` for Kotlin, or the `test/` of a group of
  /// native code such as `linux/daemon/test/`.
  static bool _hasTestFolder({required Set<String> files, required String folder}) => files.any(
    (file) => file.startsWith(folder) && file.substring(folder.length).split('/').reversed.skip(1).contains('test'),
  );
}
