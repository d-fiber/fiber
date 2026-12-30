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

import 'package:caleb_ci/src/checks/comments/comment_scanner.dart';
import 'package:caleb_ci/src/checks/finding.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:path/path.dart' as p;

/// Checks that no comment is written outside Dart: in the native code of the
/// Flutter plugins and of the example apps, and in every YAML and JSON file of
/// the repository.
///
/// Explanations belong to the Dart doc comments and to the documentation,
/// where a reader finds them; a comment in a workflow, a pubspec or a Kotlin
/// file is read by nobody and goes stale.
///
/// The native files are those of every package that declares
/// `flutter.plugin`, its example app included, and those of every example
/// app: its platform folders (`android`, `ios`, `macos`, `linux`, `windows`
/// and `web`) and its `.gitignore`. They are Kotlin, Java, Swift, C, C++,
/// Objective-C, Gradle, CMake, podspec, Podfile, properties, xcconfig,
/// Windows resource scripts, `.gitignore` and the XML family: XML, plist,
/// entitlements, storyboards, Xcode schemes and workspaces, manifests and
/// HTML.
///
/// The files that a tool writes again at each run are never checked, since
/// their comments come back after every removal; see [isToolOwned] and
/// [isGeneratedNative].
final class CommentCheck implements RepositoryCheck {
  /// The packages, to find the plugins.
  final Workspace workspace;
  static const SlashCommentScanner _kotlin = SlashCommentScanner(
    isTripleQuoteKnown: true,
    isBlockCommentNestable: true,
  );
  static const SlashCommentScanner _java = SlashCommentScanner();
  static const SlashCommentScanner _groovy = SlashCommentScanner(
    isTripleQuoteKnown: true,
    isSingleTripleQuoteKnown: true,
  );
  static const SlashCommentScanner _swift = SlashCommentScanner(
    isCharacterLiteralKnown: false,
    isTripleQuoteKnown: true,
    isBlockCommentNestable: true,
    isSwiftRawStringKnown: true,
  );
  static const SlashCommentScanner _c = SlashCommentScanner(isCppRawStringKnown: true, isPreprocessorKnown: true);
  static const SlashCommentScanner _json = SlashCommentScanner(isCharacterLiteralKnown: false);
  static const SlashCommentScanner _xcconfig = SlashCommentScanner(isCharacterLiteralKnown: false);
  static const Map<String, CommentScanner> _nativeByExtension = <String, CommentScanner>{
    '.kt': _kotlin,
    '.kts': _kotlin,
    '.java': _java,
    '.gradle': _groovy,
    '.swift': _swift,
    '.c': _c,
    '.cc': _c,
    '.cpp': _c,
    '.cxx': _c,
    '.h': _c,
    '.hh': _c,
    '.hpp': _c,
    '.m': _c,
    '.mm': _c,
    '.rc': _c,
    '.xcconfig': _xcconfig,
    '.cmake': HashCommentScanner.cmake,
    '.podspec': HashCommentScanner.ruby,
    '.rb': HashCommentScanner.ruby,
    '.properties': HashCommentScanner.properties,
    '.xml': XmlCommentScanner(),
    '.plist': XmlCommentScanner(),
    '.xib': XmlCommentScanner(),
    '.storyboard': XmlCommentScanner(),
    '.entitlements': XmlCommentScanner(),
    '.manifest': XmlCommentScanner(),
    '.xcscheme': XmlCommentScanner(),
    '.xcsettings': XmlCommentScanner(),
    '.xcworkspacedata': XmlCommentScanner(),
    '.html': XmlCommentScanner(),
  };
  static const Map<String, CommentScanner> _nativeByName = <String, CommentScanner>{
    'CMakeLists.txt': HashCommentScanner.cmake,
    'Podfile': HashCommentScanner.ruby,
    '.gitignore': HashCommentScanner.gitignore,
  };
  static const Map<String, CommentScanner> _dataByExtension = <String, CommentScanner>{
    '.yaml': YamlCommentScanner(),
    '.yml': YamlCommentScanner(),
    '.json': _json,
  };
  static const List<String> _generatedMarkers = <String>[
    'Generated file. Do not edit.',
    'Generated file, do not edit.',
    'GENERATED CODE - DO NOT MODIFY',
    'Autogenerated from Pigeon',
  ];

  /// The folders of a Flutter app that hold the code of each platform.
  static const List<String> platformFolders = <String>['android', 'ios', 'macos', 'linux', 'windows', 'web'];

  /// The folders that a tool fills and rewrites, never checked wherever they
  /// are: the Flutter tool (`ephemeral`, `.symlinks`, `build`, `.dart_tool`),
  /// CocoaPods (`Pods`), Gradle (`.gradle`, `.cxx`) and Xcode (`xcuserdata`).
  static const List<String> toolOwnedFolders = <String>[
    'ephemeral',
    '.symlinks',
    'build',
    '.dart_tool',
    'Pods',
    '.gradle',
    '.cxx',
    'xcuserdata',
  ];

  /// The starts of the names of the files that `flutter pub get` and
  /// `flutter build` write again at each run, such as
  /// `GeneratedPluginRegistrant.swift`, `generated_plugins.cmake` and
  /// `Flutter/Generated.xcconfig`.
  static const List<String> toolOwnedFilePrefixes = <String>[
    'GeneratedPluginRegistrant',
    'generated_plugin_registrant',
    'generated_plugins',
    'Generated.xcconfig',
    'flutter_export_environment',
  ];

  /// The extensions of the files that Xcode owns: Xcode writes a
  /// `/* Begin PBXBuildFile section */` or `/* AppDelegate.swift */` comment
  /// beside each object of a `project.pbxproj` at each save.
  static const List<String> toolOwnedExtensions = <String>['.pbxproj'];

  /// A check of the plugins of [workspace].
  const CommentCheck(this.workspace);

  @override
  String get name => 'No comment outside Dart';

  @override
  List<Finding> run(Repository repository) {
    final plugins = <Package>[
      for (final package in workspace.packages)
        if (package.pubspec.isPlugin) package,
    ];
    final files = repository.files();
    final apps = exampleApps(files);
    final findings = <Finding>[];
    for (final path in files) {
      if (isToolOwned(path) || repository.isLink(path)) continue;
      final isNative = plugins.any((plugin) => plugin.contains(path)) || isExampleAppNative(path: path, apps: apps);
      final scanner = scannerFor(path: path, isNative: isNative);
      if (scanner == null) continue;
      final source = repository.read(path);
      if (isGeneratedNative(source)) continue;
      for (final line in scanner.commentLines(source)) {
        if (_isDirective(path: path, source: source, line: line)) continue;
        findings.add(
          Finding(
            path: path,
            line: line,
            message: _message(source: source, line: line),
          ),
        );
      }
    }
    return findings;
  }

  /// The scanner of the file at [path], or null when the file may hold
  /// comments.
  ///
  /// YAML and JSON files are always checked; native files only when [isNative]
  /// is true, that is inside a plugin or an example app.
  static CommentScanner? scannerFor({required String path, required bool isNative}) {
    final extension = p.posix.extension(path);
    final data = _dataByExtension[extension];
    if (data != null) return data;
    if (!isNative) return null;
    return _nativeByName[p.posix.basename(path)] ?? _nativeByExtension[extension];
  }

  /// The folders of the example apps among [files]: the folders with a
  /// `pubspec.yaml`, inside an `example` folder or named `example`, that hold
  /// at least one of the [platformFolders].
  ///
  /// `example/app`, `fiber/services/example` and
  /// `targets/app/example/navigator` are example apps; `targets/app/example`,
  /// whose packages have no platform folder, is not.
  static List<String> exampleApps(Iterable<String> files) {
    final paths = files.toList();
    final apps = <String>[];
    for (final path in paths) {
      if (p.posix.basename(path) != 'pubspec.yaml') continue;
      final directory = p.posix.dirname(path);
      if (!p.posix.split(directory).contains('example')) continue;
      final hasPlatform = platformFolders.any((folder) => paths.any((file) => file.startsWith('$directory/$folder/')));
      if (hasPlatform) apps.add(directory);
    }
    return apps..sort();
  }

  /// Whether the file at [path] is a native file of one of the example
  /// [apps]: a file of one of its [platformFolders], or its `.gitignore`.
  static bool isExampleAppNative({required String path, required List<String> apps}) =>
      apps.any((app) => path == '$app/.gitignore' || platformFolders.any((folder) => path.startsWith('$app/$folder/')));

  /// Whether the file at [path] is written again by a tool at each run, so
  /// that a comment in it would come back after its removal.
  ///
  /// It is a file inside one of the [toolOwnedFolders], a file whose name
  /// starts with one of the [toolOwnedFilePrefixes], or a file with one of
  /// the [toolOwnedExtensions].
  static bool isToolOwned(String path) {
    final segments = p.posix.split(path);
    final folders = segments.take(segments.length - 1);
    if (folders.any(toolOwnedFolders.contains)) return true;
    final name = segments.last;
    if (toolOwnedFilePrefixes.any(name.startsWith)) return true;
    return toolOwnedExtensions.contains(p.posix.extension(name));
  }

  /// Whether [source] was written by a tool, such as the plugin registrant
  /// that `flutter pub get` writes in the folders of the example app.
  ///
  /// The tool writes its comments again at each run, so they are not checked.
  static bool isGeneratedNative(String source) {
    final start = source.length > 300 ? source.substring(0, 300) : source;
    return _generatedMarkers.any(start.contains);
  }

  /// Whether the comment at [line] is a directive a tool requires, such as
  /// the `// swift-tools-version` first line of a `Package.swift`.
  static bool _isDirective({required String path, required String source, required int line}) =>
      line == 1 && p.posix.basename(path) == 'Package.swift' && source.startsWith('// swift-tools-version');

  static String _message({required String source, required int line}) {
    final lines = source.split('\n');
    final text = line <= lines.length ? lines[line - 1].trim() : '';
    final excerpt = text.length > 70 ? '${text.substring(0, 70)}...' : text;
    return 'comment: $excerpt';
  }
}
