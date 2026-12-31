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

import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:fiber_backend_engine/fiber_backend_engine.dart';
import 'package:fiber_backend_engine/kit.dart'
    show
        UploadAppend,
        UploadHeld,
        UploadRefusal,
        UploadRefused,
        newUploadSession,
        planUploadChunk,
        uploadChunkBytes,
        uploadSessionOf,
        uploadStagingPrefix,
        uploadStartRefusal;
import 'package:fiber_backend_services/src/bucket/bucket_capability.dart';
import 'package:fiber_backend_services/src/bucket/index/gen/database.dart';
import 'package:fiber_backend_services/src/bucket/object_store.dart';
import 'package:fiber_backend_services/src/bucket/visibility.dart';
import 'package:fiber_backend_services/src/database/table/write/write_result.dart';

/// The journal of the uploads sent in parts.
const Logger _log = Logger('bucket:uploads');

/// The folder of the private bucket where the parts of an upload wait,
/// `.uploads/`, which the reconciliation of the bucket leaves out: the
/// prefix the kit writes in every key it gives (`uploadSessionOf`), read
/// from it.
String get stagingPrefix => uploadStagingPrefix;

/// The uploads a client sends in parts to a route `Upload`, between their
/// first request and their last: where each one stands, and where its parts
/// wait.
///
/// A large file sent in one request is lost whole when a phone changes
/// network halfway. Sent in parts of [uploadChunkBytes], a lost request
/// costs one part, and the next part may reach any instance of the server:
/// the parts go straight into the private bucket as one resumable upload
/// of the store, under `.uploads/<id>`, and the count of what arrived lives
/// in the row `__storage_uploads__` of the upload. The client holds a token
/// of 32 random bytes the kit draws from the system; the row is keyed by
/// its SHA-256, so a copy of the database lets nobody resume an upload.
///
/// [start] opens an upload, [find] reads it back from its token, [receive]
/// takes one part, [bytesOf] reads the whole file once its last part
/// arrived, and [finish] or [cancel] remove what it left. An upload
/// nobody touches for [lifetime] is swept by the next [start] of any
/// instance, its parts abandoned in the store.
///
/// ```dart
/// final uploads = PendingUploads.current;
/// final started = await uploads.start(path: '/videos', account: null, name: 'clip.mp4', size: 20 << 20, data: null);
/// final upload = await uploads.find(token: started.token, path: '/videos', account: null);
/// final outcome = await uploads.receive(upload, offset: 0, part: firstPart);
/// ```
final class PendingUploads implements ResumableUploads {
  /// The store the parts go to.
  final ResumableObjectStore _store;

  /// The uploads whose parts wait in [_store].
  PendingUploads(this._store);

  /// The uploads of the store `BucketCapability` opened.
  ///
  /// Throws a [StateError] when that store keeps no resumable upload, as a
  /// store a project wrote may not.
  static PendingUploads get current => switch (BucketCapability.store) {
    final ResumableObjectStore store => PendingUploads(store),
    _ => throw StateError(
      'A route Upload needs a store that keeps resumable uploads, S3, Cloud '
      'Storage or MemoryObjectStore.',
    ),
  };

  /// How long an upload lives after its last request, a day: long enough
  /// for a phone that lost its network to come back, short enough that the
  /// parts of an upload given up are not billed for long.
  static Duration get lifetime => Policy.duration('uploads.lifetime_ms');

  /// How many expired uploads one [start] sweeps, ten: enough to keep up
  /// with a server that starts uploads, few enough that a start stays
  /// quick.
  static int get _sweptPerStart => Policy.count('uploads.swept_per_start');

  /// Checks the [name] and the [size] of an upload, so that a route's own
  /// check only ever sees a name that is one file and a size it can take.
  ///
  /// Throws a [Refusal] when the kit refuses them: `invalid` for an empty
  /// file or a name that is not one file, `tooLarge` past [maxFileBytes].
  @override
  void checkStart({required String name, required int size, required int maxFileBytes}) {
    if (uploadStartRefusal(name: name, size: size, maxFileBytes: maxFileBytes) case final refusal?) {
      throw _refusalOf(refusal);
    }
  }

  /// Opens an upload of [size] bytes named [name], for the request path
  /// [path] and the [account] that sends it, null for an anonymous caller,
  /// with [data], the JSON the client sent beside the file, and answers the
  /// token that resumes it.
  ///
  /// The caller checks [name] and [size] first, by [checkStart]. It sweeps
  /// the expired uploads first, a few at a time.
  @override
  Future<StartedUpload> start({
    required String path,
    required String? account,
    required String name,
    required int size,
    required String? data,
  }) async {
    await _sweep();
    final session = newUploadSession();
    final handle = await _store.startResumable(session.stagingKey);
    final expiresAt = Clock.now().add(lifetime);
    final written = await pendingUploadTable.insert(
      PendingUploadDraft(
        id: PendingUploadId(session.id),
        path: path,
        account: account,
        handle: handle,
        name: name,
        byteSize: size,
        data: data,
        expiresAt: expiresAt,
      ),
    );
    if (written case Rejected(:final refusal)) {
      await _store.abortResumable(key: session.stagingKey, handle: handle);
      throw StateError('The upload was not recorded: ${refusal.message}');
    }
    return StartedUpload(token: session.token, expiresAt: expiresAt);
  }

  /// The upload under way that [token] resumes, sent to [path] by
  /// [account].
  ///
  /// Throws a [Refusal.missing] when no upload has the token, when it
  /// expired, or when it belongs to another path or another account, the
  /// same refusal for all, so that a guess learns nothing.
  @override
  Future<PendingFile> find({required String token, required String path, required String? account}) async {
    final session = uploadSessionOf(token);
    final upload = session == null ? null : await pendingUploadTable.key(PendingUploadId(session.id)).get();
    if (upload == null || upload.path != path || upload.account != account || !upload.expiresAt.isAfter(Clock.now())) {
      throw const Refusal.missing(
        'No upload under way has this token; start the upload again.',
      );
    }
    return _PendingRow(upload);
  }

  /// Takes [part], the bytes of [upload] that start at [offset], and
  /// answers what the upload holds after it.
  ///
  /// A part that starts where the upload stopped goes to the store, then
  /// the row counts it, only if no other request counted it meanwhile; a
  /// part the upload holds already, sent again after a lost answer, is
  /// acknowledged without being stored twice. The part that ends the file
  /// closes the object, and answers [UploadComplete], again when it is sent
  /// again. Throws a [Refusal]: `invalid` for a part off its place or of
  /// the wrong length, `conflict` for a part after a gap.
  @override
  Future<UploadProgress> receive({
    required PendingFile upload,
    required int offset,
    required Uint8List part,
  }) async {
    final row = _rowOf(upload);
    switch (planUploadChunk(
      size: row.byteSize,
      received: row.received,
      offset: offset,
      length: part.length,
    )) {
      case UploadRefused(:final refusal):
        throw _refusalOf(refusal);
      case UploadHeld(:final isLast):
        return isLast ? UploadComplete(upload) : UploadPartial(row.received);
      case UploadAppend(part: final number, :final isLast):
        await _store.sendResumable(
          key: _stagingKeyOf(row),
          handle: row.handle,
          part: part,
          number: number,
          offset: offset,
          total: row.byteSize,
        );
        final received = offset + part.length;
        await pendingUploadTable
            .where((o) => o.id.eq(row.id)..received.eq(offset))
            .update(
              (o) => o
                ..received(received)
                ..expiresAt(Clock.now().add(lifetime)),
            );
        return isLast ? UploadComplete(upload) : UploadPartial(received);
    }
  }

  /// The bytes of [upload] once its last part arrived, read from the store
  /// a part at a time, the next part asked for while the one before is
  /// read, so that a route that copies the file waits on the network once.
  ///
  /// The stream holds at most two parts, 16 MiB, whatever the size of the
  /// file. It throws a [StateError] when the store answers less than the
  /// file holds.
  @override
  Stream<List<int>> bytesOf(PendingFile upload) async* {
    final row = _rowOf(upload);
    final key = _stagingKeyOf(row);
    final size = row.byteSize;
    Future<Uint8List> read(int start) async {
      final end = min(start + uploadChunkBytes, size);
      final bytes = await _store.key(key, visibility: Visibility.private).get(start: start, end: end);
      if (bytes == null || bytes.length != end - start) {
        throw StateError('The store holds less of the row than it sent.');
      }
      return bytes;
    }

    Future<Uint8List>? next = read(0);
    try {
      for (var start = 0; start < size; start += uploadChunkBytes) {
        final current = next!;
        final following = start + uploadChunkBytes;
        next = following < size ? read(following) : null;
        yield await current;
      }
    } finally {
      next?.ignore();
    }
  }

  /// Removes what [upload] left once its route answered for good: the file
  /// its parts made, then its row.
  @override
  Future<void> finish(PendingFile upload) async {
    final row = _rowOf(upload);
    await _store.keys([_stagingKeyOf(row)], visibility: Visibility.private).delete();
    await _forget(row.id);
  }

  /// Abandons [upload] at the request of its client: its parts in the
  /// store, the file they may already make, then its row.
  @override
  Future<void> cancel(PendingFile upload) async {
    final row = _rowOf(upload);
    final key = _stagingKeyOf(row);
    await _store.abortResumable(key: key, handle: row.handle);
    await _store.keys([key], visibility: Visibility.private).delete();
    await _forget(row.id);
  }

  /// Abandons a few uploads past their expiry, each claimed by the removal
  /// of its row, so that two instances never abandon the same one; one the
  /// store refuses to abandon is written to the journal, and its parts are
  /// left to the store, which drops them on its own after a week.
  Future<void> _sweep() async {
    final now = Clock.now();
    final expired = await pendingUploadTable.where((o) => o.expiresAt.lt(now)).limit(_sweptPerStart).get();
    for (final upload in expired) {
      final claimed = await pendingUploadTable.where((o) => o.id.eq(upload.id)..expiresAt.lt(now)).delete();
      if (claimed case Written(value: 1)) {
        final key = _stagingKeyOf(upload);
        try {
          await _store.abortResumable(key: key, handle: upload.handle);
          await _store.keys([key], visibility: Visibility.private).delete();
        } on Object catch (error) {
          _log.warning(
            message: 'expired upload not abandoned',
            fields: {'upload': upload.id, 'error': '$error'},
          );
        }
      }
    }
  }

  /// Removes the row [id].
  Future<void> _forget(PendingUploadId id) => pendingUploadTable.where((o) => o.id.eq(id)).delete();

  /// The row of [file], which [find] read.
  ///
  /// Throws an [ArgumentError] for an upload another [ResumableUploads]
  /// read.
  static PendingUpload _rowOf(PendingFile file) => switch (file) {
    _PendingRow(:final row) => row,
    _ => throw ArgumentError.value(file, 'file', 'An upload PendingUploads did not read'),
  };

  /// The key the parts of [upload] go to.
  static String _stagingKeyOf(PendingUpload upload) => '$stagingPrefix${upload.id}';

  /// The refusal of scribe [refusal] stands for.
  static Refusal _refusalOf(UploadRefusal refusal) => switch (refusal.kind) {
    'tooLarge' => Refusal.tooLarge(refusal.message),
    'conflict' => Refusal.conflict(refusal.message),
    _ => Refusal.invalid(message: refusal.message, field: refusal.field),
  };
}

/// An upload under way, read from its row.
final class _PendingRow implements PendingFile {
  /// The row of the upload.
  final PendingUpload row;

  /// The upload of [row].
  const _PendingRow(this.row);

  @override
  String get id => row.id.value;

  @override
  String get name => row.name;

  @override
  int get byteSize => row.byteSize;

  @override
  int get received => row.received;

  @override
  DateTime get expiresAt => row.expiresAt;

  @override
  String? get data => row.data;
}
