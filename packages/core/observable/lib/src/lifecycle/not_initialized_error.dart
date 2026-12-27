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

/// A member was called on a class whose static `initialize` has not
/// completed.
///
/// It is a mistake in the code that calls the member, so it is an [Error]
/// to fix, not an exception to catch: await the static `initialize` of the
/// class before reading or changing it. A test matches it with
/// `throwsA(isA<NotInitializedError>())`.
///
/// A class that lives once per process keeps its lifecycle in statics, and
/// throws it with its own [name] from a member called before that setup:
///
/// ```dart
/// final class Database {
///   static final ObservableBoolean _isInitialized = ObservableBoolean();
///
///   static Observable<bool> get isInitialized => _isInitialized.observable();
///
///   static Future<void> initialize({required String path}) async {
///     await _connect(path);
///     _isInitialized.set(true);
///   }
///
///   static Lease lease() {
///     if (_isInitialized.isFalse) throw NotInitializedError(name: 'Database');
///     return _leaseNext();
///   }
/// }
///
/// Database.lease(); // throws NotInitializedError: Database is not initialized: await Database.initialize() first.
/// ```
///
/// A state with another way out gives its own [remedy]:
///
/// ```dart
/// throw NotInitializedError(name: 'JobsDao', remedy: 'lease a new one from Database.lease()');
/// ```
final class NotInitializedError extends Error {
  /// The name of what is not initialized, such as a class.
  final String name;

  /// What to write instead, `await <name>.initialize() first` unless the
  /// error was given another one.
  final String remedy;

  /// The error of a member of [name] called before its setup completed,
  /// which [remedy] tells how to fix.
  NotInitializedError({required this.name, String? remedy}) : remedy = remedy ?? 'await $name.initialize() first';

  /// What went wrong and what to write instead.
  String get message => '$name is not initialized: $remedy.';

  @override
  String toString() => 'NotInitializedError: $message';
}
