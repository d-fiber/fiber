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

import 'package:fiber_app_services/fiber_app_services.dart';

part '../../gen/analytika/storage/storage_service.g.dart';
part '../../gen/jobs/storage/storage_service.g.dart';
part '../../gen/log/storage/storage_service.g.dart';

const Duration _trimPeriod = Duration(hours: 12);
const int _megabyte = 1024 * 1024;

final PreferenceInt _mediaBudgetBytes = PreferenceInt(
  key: 'media_budget_bytes',
  defaultValue: 100 * _megabyte,
  min: 10 * _megabyte,
  max: 1024 * _megabyte,
);
final PreferenceDuration _mediaMaxAge = PreferenceDuration(
  key: 'media_max_age',
  defaultValue: const Duration(days: 30),
);

@Log(tag: 'storage')
abstract final class StorageLogs {
  @InfoLog('The {kind} kept from the network deleted: {bytes} bytes.')
  void cleared({required MediaKind kind, required int bytes});

  @InfoLog('The media kept from the network trimmed from {before} to {after} bytes.')
  void trimmed({required int before, required int after});

  @DebugLog('The media store is not in use yet: nothing to trim.')
  void trimSkipped();
}

@Analytics(tag: 'storage')
abstract final class StorageAnalytics {
  @Track()
  void cleared({required MediaKind kind, required int bytes});

  @Track()
  void trimmed({required int freedBytes});
}

@Job(name: 'trim_media')
final class TrimMedia extends JobTask {
  const TrimMedia();

  @override
  Duration? get every => _trimPeriod;

  @override
  JobPriority get priority => JobPriority.low;

  @override
  Future<JobOutcome> run(JobContext context) async {
    await context.service<StorageService>().trimWhenUsed();
    return const JobOutcome.done();
  }
}

/// The images and the videos the screens keep from the network: how much room each kind takes, and how it is kept
/// under a budget, every twelve hours and when asked. The store opens on its first use rather than at the start of
/// the app, so a launch that never shows or trims the media does not pay for it.
abstract interface class StorageService {
  /// How many files of each kind are kept, and how many bytes they take.
  Observable<List<MediaUsage>> get usage;

  /// The bytes the media may take before the oldest are deleted, from 10 MiB to 1 GiB.
  Observable<int> get mediaBudgetBytes;

  /// How long a medium is kept after its last use.
  Observable<Duration> get mediaMaxAge;

  /// Deletes every medium of [kind], and the room it took.
  Future<void> clear(MediaKind kind);

  /// Deletes the media older than [mediaMaxAge], then the least used until they fit in [mediaBudgetBytes].
  Future<void> trim();

  /// Trims like [trim] once the store is in use, as the job every twelve hours asks: a run of the app that never
  /// shows the media adds none, so the media past their age wait for the next run that does.
  Future<void> trimWhenUsed();

  /// Changes the room the media may take, as [mediaBudgetBytes] reads.
  Future<void> setMediaBudgetBytes(int bytes);

  /// Changes how long a medium is kept, as [mediaMaxAge] reads.
  Future<void> setMediaMaxAge(Duration age);
}

@Service()
final class StorageServiceImpl extends ServiceImpl implements StorageService {
  final ObservableObject<List<MediaUsage>> _usage = ObservableObject<List<MediaUsage>>(value: const <MediaUsage>[]);

  @override
  Observable<List<MediaUsage>> get usage => readUsage();

  @override
  Observable<int> get mediaBudgetBytes => _mediaBudgetBytes.observable();

  @override
  Observable<Duration> get mediaMaxAge => _mediaMaxAge.observable();

  @override
  Future<void> clear(MediaKind kind) async {
    await initializeStore();
    final bytes = readBytesOf(kind);
    await deleteKind(kind);
    refreshUsage();
    log.storage.cleared(kind: kind, bytes: bytes);
    trackCleared(kind: kind, bytes: bytes);
  }

  @override
  Future<void> trim() async {
    await initializeStore();
    final before = readTotalBytes();
    await deleteOverBudget();
    refreshUsage();
    logTrimmed(before);
  }

  @override
  Future<void> trimWhenUsed() async {
    if (!readIsInitialized()) {
      log.storage.trimSkipped();
      return;
    }
    await trim();
  }

  @override
  Future<void> setMediaBudgetBytes(int bytes) => saveMediaBudgetBytes(bytes);

  @override
  Future<void> setMediaMaxAge(Duration age) => saveMediaMaxAge(age);

  @override
  Future<void> initialize() async => listenToStorage();
}

extension on StorageServiceImpl {
  Observable<List<MediaUsage>> readUsage() {
    if (!NetworkMediaStore.isInitialized.value) unawaited(initializeStore().then((_) => refreshUsage()));
    return _usage.observable();
  }

  Future<void> initializeStore() => NetworkMediaStore.initialize();

  void refreshUsage() => _usage.value = List<MediaUsage>.unmodifiable(NetworkMediaStore.usage());

  int readBytesOf(MediaKind kind) => NetworkMediaStore.kind(kind).totalBytes();

  Future<void> deleteKind(MediaKind kind) => NetworkMediaStore.kind(kind).delete();

  void trackCleared({required MediaKind kind, required int bytes}) =>
      analytika.storage.cleared(kind: kind, bytes: bytes);

  int readTotalBytes() => NetworkMediaStore.all.totalBytes();

  Future<void> deleteOverBudget() async {
    await NetworkMediaStore.olderThan(age: _mediaMaxAge.value).delete();
    await NetworkMediaStore.keepUnder(maxBytes: _mediaBudgetBytes.value);
  }

  void logTrimmed(int before) {
    final after = readTotalBytes();
    log.storage.trimmed(before: before, after: after);
    analytika.storage.trimmed(freedBytes: before - after);
  }

  bool readIsInitialized() => NetworkMediaStore.isInitialized.value;

  Future<bool> saveMediaBudgetBytes(int bytes) => _mediaBudgetBytes.set(bytes);

  Future<bool> saveMediaMaxAge(Duration age) => _mediaMaxAge.set(age);

  void listenToStorage() =>
      daemon.storage.stream.where((_) => NetworkMediaStore.isInitialized.value).listen((_) => refreshUsage());
}
