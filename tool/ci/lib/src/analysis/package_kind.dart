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

import 'package:caleb_ci/src/workspace/pubspec.dart';

/// The umbrella packages of Fiber, whose libraries for tests export
/// `flutter_test`.
///
/// A package that depends on one of them, such as the services package or
/// the app of a Fiber project, needs the Flutter SDK, even when its own
/// pubspec lists neither `flutter` nor `flutter_test`.
const List<String> umbrellaPackages = <String>['fiber_app', 'fiber_app_services'];

/// The SDK a package needs: its dependencies are fetched with it.
///
/// ```dart
/// PackageKind.of(pubspec).value; // 'flutter'
/// ```
enum PackageKind {
  /// A pure Dart package, fetched with `dart pub get`.
  dart('dart'),

  /// A package that depends on the Flutter SDK, fetched with `flutter pub get`.
  flutter('flutter');

  /// The command of the SDK, `dart` or `flutter`.
  final String value;

  const PackageKind(this.value);

  /// The kind of the package of [pubspec].
  static PackageKind of(Pubspec pubspec) =>
      pubspec.isFlutterUsed || umbrellaPackages.any(pubspec.dependsOn) ? PackageKind.flutter : PackageKind.dart;
}
