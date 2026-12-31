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

import 'dart:typed_data';

/// The uploads a client sends in parts to a route `Upload`, between their
/// first request and their last: where each one stands, and where its parts
/// wait.
///
/// A large file sent in one request is lost whole when a phone changes
/// network halfway. Sent in parts, a lost request costs one part, and the
/// next part may reach any instance of the server. fiber_backend_services
/// keeps the parts in the bucket and the count of what arrived in the
/// database; the server of fiber_backend reads them through this interface.
///
/// ```dart
/// final started = await uploads.start(path: '/videos', account: null, name: 'clip.mp4', size: 20 << 20, data: null);
/// final upload = await uploads.find(token: started.token, path: '/videos', account: null);
/// final progress = await uploads.receive(upload: upload, offset: 0, part: firstPart);
/// ```
abstract interface class ResumableUploads {
  /// Checks the [name] and the [size] of an upload, so that a route's own
  /// check only ever sees a name that is one file and a size it can take.
  ///
  /// Throws a `Refusal`: `invalid` for an empty file or a name that is not
  /// one file, `tooLarge` past [maxFileBytes].
  void checkStart({required String name, required int size, required int maxFileBytes});

  /// Opens an upload of [size] bytes named [name], for the request path
  /// [path] and the [account] that sends it, null for an anonymous caller,
  /// with [data], the JSON the client sent beside the file, and answers the
  /// token that resumes it.
  Future<StartedUpload> start({
    required String path,
    required String? account,
    required String name,
    required int size,
    required String? data,
  });

  /// The upload under way that [token] resumes, for the request path [path]
  /// and the [account] that sends it.
  ///
  /// Throws a `Refusal.missing` when no upload under way has [token], for
  /// that path and that account.
  Future<PendingFile> find({required String token, required String path, required String? account});

  /// Takes [part], the bytes of [upload] from [offset], and answers what
  /// arrived so far, or that the last part did.
  ///
  /// Throws a `Refusal` when [offset] is not where the upload stands, or
  /// when [part] does not fit its size.
  Future<UploadProgress> receive({required PendingFile upload, required int offset, required Uint8List part});

  /// The bytes of [upload], once its last part arrived, read part by part.
  Stream<List<int>> bytesOf(PendingFile upload);

  /// Removes what [upload] left, once the route took its file.
  Future<void> finish(PendingFile upload);

  /// Abandons [upload] and removes what it left, as its client asked.
  Future<void> cancel(PendingFile upload);
}

/// An upload under way, as [ResumableUploads.find] reads it back.
///
/// ```dart
/// final upload = await uploads.find(token: token, path: '/videos', account: null);
/// print('${upload.received} of ${upload.byteSize} bytes');
/// ```
abstract interface class PendingFile {
  /// The identifier of the upload.
  String get id;

  /// The name of the file, as the client sent it.
  String get name;

  /// The size of the whole file, in bytes.
  int get byteSize;

  /// How many bytes arrived so far.
  int get received;

  /// When the upload expires unless a part arrives.
  DateTime get expiresAt;

  /// The JSON the client sent beside the file, or null.
  String? get data;
}

/// An upload [ResumableUploads.start] opened: the [token] that resumes it
/// and when it expires.
///
/// ```dart
/// final started = await uploads.start(path: '/videos', account: null, name: 'clip.mp4', size: 1 << 20, data: null);
/// print(started.token);
/// ```
final class StartedUpload {
  /// The token that resumes the upload, which only its client holds.
  final String token;

  /// When the upload expires unless a part arrives.
  final DateTime expiresAt;

  /// The upload resumed with [token] until [expiresAt].
  const StartedUpload({required this.token, required this.expiresAt});
}

/// What one part of an upload brought: more bytes, or the whole file.
///
/// ```dart
/// switch (await uploads.receive(upload: upload, offset: 0, part: part)) {
///   case UploadPartial(:final received):
///     print('$received bytes so far');
///   case UploadComplete(:final upload):
///     print('${upload.name} arrived whole');
/// }
/// ```
sealed class UploadProgress {
  /// A progress of an upload.
  const UploadProgress();
}

/// A part arrived, and more are to come: [received] bytes so far.
///
/// ```dart
/// const progress = UploadPartial(1 << 20);
/// ```
final class UploadPartial extends UploadProgress {
  /// How many bytes arrived so far.
  final int received;

  /// A progress of [received] bytes.
  const UploadPartial(this.received);
}

/// The last part arrived: [upload] is whole.
///
/// ```dart
/// final complete = UploadComplete(upload);
/// ```
final class UploadComplete extends UploadProgress {
  /// The upload, whole.
  final PendingFile upload;

  /// The progress that completes [upload].
  const UploadComplete(this.upload);
}
