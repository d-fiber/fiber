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

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:caleb_ci/src/checks/finding.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/pubspec.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';

/// Checks that `fiber_app` and `fiber_app_services` keep to their side of the
/// shared features, analytika and network_media. Each one is published as
/// three packages: a foundation used by both sides, an app package that
/// `fiber_app` exports, and a services package that `fiber_app_services`
/// exports.
///
/// The app only sends what the user did; reading, changing, sending and
/// deleting it is the services' job. So `fiber_app` declares no package of
/// [servicesSide], and `fiber_app_services` none of [appSide]. Every section
/// counts, `dev_dependencies` included, and the example of each too.
///
/// A foundation listed in [appLibraries] is imported by the `lib/` of
/// `fiber_app` only through the libraries it names there: the analytics
/// give the app `recording.dart`, which writes and never reads. The network
/// media give it `caching.dart` and `files.dart`, the one exception to the
/// rule: the image cache reads, updates and deletes its own entries and
/// files, the housekeeping of a cache rather than data the services own,
/// while what the services measure and announce stays in
/// `fiber_network_media.dart`.
///
/// ```dart
/// final check = SharedPackagesCheck(Workspace.load(repository: repository));
/// check.run(repository); // empty while both sides keep to their part
/// ```
final class SharedPackagesCheck implements RepositoryCheck {
  /// The packages of the repository.
  final Workspace workspace;

  /// The package of the app side.
  static const String app = 'fiber_app';

  /// The package of the services side.
  static const String services = 'fiber_app_services';

  /// [app] and the app packages it exports.
  static const List<String> appSide = <String>[app, 'fiber_app_analytika', 'fiber_app_network_media'];

  /// [services] and the services packages it exports.
  static const List<String> servicesSide = <String>[
    services,
    'fiber_services_analytika',
    'fiber_services_network_media',
  ];

  /// The libraries of a foundation that the `lib/` of the app side may
  /// import, by the name of the foundation; a foundation left out may be
  /// imported through any of its libraries.
  static const Map<String, List<String>> appLibraries = <String, List<String>>{
    'fiber_analytika': <String>['recording.dart'],
    'fiber_network_media': <String>['caching.dart', 'files.dart'],
  };

  /// A check of [workspace].
  const SharedPackagesCheck(this.workspace);

  @override
  String get name => 'The shared packages keep the app and the services apart';

  @override
  List<Finding> run(Repository repository) => <Finding>[
    for (final package in workspace.packages)
      for (final pubspec in <Pubspec>[package.pubspec, ?package.example])
        if (package.name == app)
          ..._declarations(
            pubspec: pubspec,
            forbidden: servicesSide,
            reason:
                'of the services side: the app only sends what the user '
                'did, the services read, send and delete it.',
          )
        else if (package.name == services)
          ..._declarations(
            pubspec: pubspec,
            forbidden: appSide,
            reason:
                'of the app side: the services never depend on the app, '
                'which depends on them.',
          ),
    for (final package in workspace.packages)
      if (package.name == app) ..._imports(repository: repository, package: package),
  ];

  static List<Finding> _declarations({
    required Pubspec pubspec,
    required List<String> forbidden,
    required String reason,
  }) => <Finding>[
    for (final dependency in pubspec.dependencies)
      if (forbidden.contains(dependency.name))
        Finding(
          path: '${pubspec.directory}/pubspec.yaml',
          message:
              '${dependency.section.key} declares ${dependency.name}, '
              '$reason',
        ),
  ];

  static List<Finding> _imports({required Repository repository, required Package package}) => <Finding>[
    for (final path in repository.files())
      if (path.startsWith('${package.path}/lib/') && path.endsWith('.dart'))
        ..._importsOf(path: path, source: repository.read(path)),
  ];

  static List<Finding> _importsOf({required String path, required String source}) {
    if (isGeneratedDart(path: path, source: source)) return const <Finding>[];
    final unit = parseString(content: source, throwIfDiagnostics: false).unit;
    return <Finding>[
      for (final directive in unit.directives)
        if (directive is NamespaceDirective)
          if (_forbiddenUri(directive.uri.stringValue) case final uri?)
            Finding(
              path: path,
              line: unit.lineInfo.getLocation(directive.offset).lineNumber,
              message:
                  'imports $uri: the app side reaches '
                  '${_packageOf(uri)} only through '
                  '${appLibraries[_packageOf(uri)]!.join(', ')}; the rest '
                  'belongs to the services.',
            ),
    ];
  }

  /// [uri] when it is a library of a foundation of [appLibraries] that the
  /// app side may not import, `null` otherwise.
  static String? _forbiddenUri(String? uri) {
    if (uri == null || !uri.startsWith('package:')) return null;
    final package = _packageOf(uri);
    final allowed = appLibraries[package];
    if (allowed == null) return null;
    final library = uri.substring('package:$package/'.length);
    return allowed.contains(library) ? null : uri;
  }

  static String _packageOf(String uri) => uri.substring('package:'.length).split('/').first;
}
