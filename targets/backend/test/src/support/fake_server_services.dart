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

import 'package:fiber_backend_engine/fiber_backend_engine.dart';
import 'package:fiber_backend_engine/kit.dart' as kit;
import 'package:fiber_backend_engine/operations.dart' as operations;

/// Services that open nothing, for a test of the server: the callers of
/// [callers] are proven by their token, and [pendingUploads] keeps the
/// uploads, when given.
///
/// ```dart
/// final class _App extends ScribeServer {
///   @override
///   ServerServices get services => const FakeServerServices();
/// }
/// ```
final class FakeServerServices implements ServerServices {
  /// The caller each access token proves.
  final Map<String, AuthenticatedCaller> callers;

  /// The uploads [uploads] answers, null when the project keeps none.
  final ResumableUploads? pendingUploads;

  /// What it did, in order: `start 2`, `quiesce`, `stop`.
  final List<String>? calls;

  /// Whether [start] opens Valkey and the database.
  final bool isOpeningStores;

  /// The pool [start] opened, in the isolate that started.
  static operations.PostgresPoolHandle? _pool;

  /// Services proving [callers], keeping [pendingUploads], recording into
  /// [calls], opening Valkey and the database when [isOpeningStores].
  const FakeServerServices({this.callers = const {}, this.pendingUploads, this.calls, this.isOpeningStores = false});

  @override
  bool get isAuthInitialized => callers.isNotEmpty;

  /// Opens Valkey and a pool of the database from `VALKEY_URL` and
  /// `DATABASE_URL`, when [isOpeningStores], so that the readiness probe of
  /// the engine, which follows them, answers 200 as behind real services.
  @override
  Future<void> start(int isolates) async {
    calls?.add('start $isolates');
    if (!isOpeningStores) return;
    await Valkey.initialize(Environment.current.get<String>('VALKEY_URL'));
    final address = Uri.parse(Environment.current.get<String>('DATABASE_URL'));
    final credentials = address.userInfo.split(':');
    _pool = await operations.PostgresPoolHandle.initialize(
      endpoints: [operations.PostgresEndpoint(host: address.host, port: address.port)],
      database: address.path.substring(1),
      user: credentials.first,
      password: credentials.length > 1 ? credentials.last : null,
      encryption: operations.PostgresEncryption.disable,
    );
    operations.followDatabaseHealth(_pool!);
  }

  @override
  Future<void> quiesce() async => calls?.add('quiesce');

  /// Closes what [start] opened.
  @override
  Future<void> stop() async {
    calls?.add('stop');
    if (!isOpeningStores) return;
    _pool?.dispose();
    await Valkey.dispose();
  }

  @override
  Future<AuthenticatedCaller?> callerOf(String token) async => callers[token];

  @override
  ResumableUploads get uploads => pendingUploads ?? (throw StateError('This project keeps no resumable upload.'));
}

/// The uploads of a test, kept in memory, on the rules of the kit that
/// fiber_backend_services follows in the bucket and the database: the same
/// checks of a start, the same plan of each part, and the same sweep of the
/// uploads no part reached for their lifetime.
///
/// ```dart
/// final uploads = MemoryUploads();
/// final services = FakeServerServices(pendingUploads: uploads);
/// ```
final class MemoryUploads implements ResumableUploads {
  /// Each upload under way, by its token.
  final Map<String, MemoryFile> files = {};

  /// The count of the uploads started, which names the next one.
  int _started = 0;

  @override
  void checkStart({required String name, required int size, required int maxFileBytes}) {
    if (kit.uploadStartRefusal(name: name, size: size, maxFileBytes: maxFileBytes) case final refusal?) {
      throw _refusalOf(refusal);
    }
  }

  @override
  Future<StartedUpload> start({
    required String path,
    required String? account,
    required String name,
    required int size,
    required String? data,
  }) async {
    final now = Clock.now();
    files.removeWhere((_, file) => file.expiresAt.isBefore(now));
    final token = 'token-${_started++}'.padRight(43, 'x');
    final file = MemoryFile(
      id: token,
      path: path,
      account: account,
      name: name,
      byteSize: size,
      data: data,
      expiresAt: now.add(_lifetime),
    );
    files[token] = file;
    return StartedUpload(token: token, expiresAt: file.expiresAt);
  }

  @override
  Future<PendingFile> find({required String token, required String path, required String? account}) async {
    final file = files[token];
    if (file == null || file.path != path || file.account != account || !file.expiresAt.isAfter(Clock.now())) {
      throw const Refusal.missing('No upload under way has this token; start the upload again.');
    }
    return file;
  }

  @override
  Future<UploadProgress> receive({required PendingFile upload, required int offset, required Uint8List part}) async {
    final file = upload as MemoryFile;
    switch (kit.planUploadChunk(size: file.byteSize, received: file.received, offset: offset, length: part.length)) {
      case kit.UploadRefused(:final refusal):
        throw _refusalOf(refusal);
      case kit.UploadHeld(:final isLast):
        return isLast ? UploadComplete(file) : UploadPartial(file.received);
      case kit.UploadAppend(:final isLast):
        file.bytes.add(part);
        file.expiresAt = Clock.now().add(_lifetime);
        return isLast ? UploadComplete(file) : UploadPartial(file.received);
    }
  }

  @override
  Stream<List<int>> bytesOf(PendingFile upload) => Stream.value((upload as MemoryFile).bytes.toBytes());

  @override
  Future<void> finish(PendingFile upload) async => files.remove(upload.id);

  @override
  Future<void> cancel(PendingFile upload) async => files.remove(upload.id);

  /// How long an upload no part reaches is kept, the policy of the kit.
  static Duration get _lifetime => Policy.duration('uploads.lifetime_ms');

  /// The refusal of the kit [refusal] stands for.
  static Refusal _refusalOf(kit.UploadRefusal refusal) => switch (refusal.kind) {
    'tooLarge' => Refusal.tooLarge(refusal.message),
    'conflict' => Refusal.conflict(refusal.message),
    _ => Refusal.invalid(message: refusal.message, field: refusal.field),
  };
}

/// An upload [MemoryUploads] keeps.
final class MemoryFile implements PendingFile {
  @override
  final String id;

  /// The request path it was started on.
  final String path;

  /// The account that started it, null for an anonymous caller.
  final String? account;
  @override
  final String name;
  @override
  final int byteSize;
  @override
  final String? data;
  @override
  DateTime expiresAt;

  /// The bytes that arrived.
  final BytesBuilder bytes = BytesBuilder();

  /// An upload of [byteSize] bytes named [name].
  MemoryFile({
    required this.id,
    required this.path,
    required this.account,
    required this.name,
    required this.byteSize,
    required this.data,
    required this.expiresAt,
  });

  @override
  int get received => bytes.length;
}
