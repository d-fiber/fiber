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

import 'dart:io';

/// The partial file of a medium, where its bytes go until every one
/// arrived, as `MediaFiles.part` gives it.
///
/// A download that stops keeps it to go on from it later: [size] says how
/// many bytes it holds, and [delete] drops it to start over.
///
/// ```dart
/// final part = files.part(name);
/// final kept = await part.size();
/// if (kept != expected) await part.delete();
/// ```
final class MediaPart {
  final File _file;

  /// The partial file at [_file].
  const MediaPart(this._file);

  /// The size of the partial file, in bytes, `null` when there is none.
  ///
  /// ```dart
  /// final kept = await files.part(name).size() ?? 0;
  /// ```
  Future<int?> size() async {
    try {
      return await _file.length();
    } on FileSystemException {
      return null;
    }
  }

  /// Deletes the partial file, when there is one.
  ///
  /// ```dart
  /// await files.part(name).delete();
  /// ```
  Future<void> delete() async {
    try {
      await _file.delete();
    } on FileSystemException {
      return;
    }
  }
}
