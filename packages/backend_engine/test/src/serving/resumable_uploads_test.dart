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

import 'package:fiber_backend_engine/fiber_backend_engine.dart';
import 'package:test/test.dart';

final class _File implements PendingFile {
  @override
  String get id => 'u1';

  @override
  String get name => 'clip.mp4';

  @override
  int get byteSize => 10;

  @override
  int get received => 10;

  @override
  DateTime get expiresAt => DateTime.utc(2027);

  @override
  String? get data => null;
}

String _describe(UploadProgress progress) => switch (progress) {
  UploadPartial(:final received) => 'partial $received',
  UploadComplete(:final upload) => 'complete ${upload.name}',
};

void main() {
  test('keeps the token of a started upload and when it expires', () {
    // Arrange
    final expiresAt = DateTime.utc(2027);

    // Act
    final started = StartedUpload(token: 't', expiresAt: expiresAt);

    // Assert
    expect(started.token, 't');
    expect(started.expiresAt, expiresAt);
  });

  test('tells a part that brought more bytes from the last part', () {
    // Arrange
    final file = _File();

    // Act
    final described = [_describe(const UploadPartial(4)), _describe(UploadComplete(file))];

    // Assert
    expect(described, ['partial 4', 'complete clip.mp4']);
  });
}
