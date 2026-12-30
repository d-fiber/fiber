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

import 'package:caleb_ci/src/checks/finding.dart';
import 'package:caleb_ci/src/repository.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';

/// Checks that only `fiber_app_services` is a Flutter plugin, the one
/// package with native code, apart from the [exceptions].
///
/// The device is read in one place: the native code of fiber_app_services, which
/// a service reaches through the `daemon` getter of `ServiceImpl`. log,
/// analytika and the jobs get what they need of it through an interface they
/// own, which fiber_app_services fills when the services start. Another package
/// with native code would read the device behind the back of the services,
/// and would have to ship on Android, iOS, macOS, Windows and Linux on its
/// own.
///
/// The one exception is the haptic and sound feedback of `fiber_app` on
/// Android and iOS: the feedback of a tap or a switch is part of the UI, so
/// it ships with the widgets that give it, and no service reads it.
///
/// ```dart
/// final check = NativePluginsCheck(Workspace.load(repository: repository));
/// check.run(repository); // empty while only fiber_app_services is a plugin
/// ```
final class NativePluginsCheck implements RepositoryCheck {
  /// The packages of the repository.
  final Workspace workspace;

  /// The only packages that may declare platforms under `flutter: plugin:`.
  static const List<String> owners = <String>['fiber_app_services'];

  /// The packages that may declare native code for a reason of the UI,
  /// on the platforms each one names and no other.
  static const List<NativePluginException> exceptions = <NativePluginException>[
    NativePluginException(
      package: 'fiber_app',
      platforms: <String>['android', 'ios'],
      reason: 'the haptic and sound feedback of the device, part of the UI',
    ),
  ];

  /// A check of [workspace].
  const NativePluginsCheck(this.workspace);

  @override
  String get name => 'Only fiber_app_services has native code';

  @override
  List<Finding> run(Repository repository) => <Finding>[
    for (final package in workspace.packages)
      if (package.pubspec.isPlugin &&
          !owners.contains(package.name) &&
          !_isExcepted(package.name, package.pubspec.pluginPlatforms))
        Finding(
          path: '${package.pubspec.directory}/pubspec.yaml',
          message:
              'flutter: plugin: declares the platforms '
              '${package.pubspec.pluginPlatforms.join(', ')}, which only '
              '${owners.join(', ')} declares: read the device through the '
              'native code of fiber_app_services.',
        ),
  ];

  bool _isExcepted(String name, List<String> platforms) => exceptions.any(
    (exception) => exception.package == name && platforms.every((platform) => exception.platforms.contains(platform)),
  );
}

/// A package allowed to declare native code on some [platforms], for a
/// [reason] of the UI, such as the feedback of `fiber_app`.
///
/// ```dart
/// const exception = NativePluginException(
///   package: 'fiber_app',
///   platforms: <String>['android', 'ios'],
///   reason: 'the haptic and sound feedback of the device, part of the UI',
/// );
/// ```
final class NativePluginException {
  /// The name of the package.
  final String package;

  /// The platforms it may declare under `flutter: plugin:`.
  final List<String> platforms;

  /// Why the native code belongs to that package.
  final String reason;

  /// The exception of [package] on [platforms].
  const NativePluginException({required this.package, required this.platforms, required this.reason});
}
