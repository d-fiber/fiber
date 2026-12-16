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

/// opaldb for the projects of the Fiber team: a local database for Dart,
/// plain classes kept in a tree of files merged from per-writer journals,
/// read and written by code that build_runner generates.
///
/// This library is the API of `fiber_opaldb_dart`, whole; the package adds
/// the native engine that API calls, compiled for every target and handed
/// to the Dart build by its build hook, so that a project depends on
/// `fiber_opaldb` alone and installs nothing else.
///
/// ```dart
/// import 'package:fiber_opaldb/fiber_opaldb.dart';
///
/// import 'shop.g.dart';
///
/// export 'shop.g.dart';
///
/// final class Book {
///   final title = StringOdb();
/// }
///
/// @OpalDB()
/// abstract interface class Shop {
///   factory Shop() = $Shop;
///
///   FilesOdb<Book> get books;
/// }
/// ```
library;

export 'package:fiber_opaldb_dart/fiber_opaldb_dart.dart';
