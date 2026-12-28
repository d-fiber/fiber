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

import 'package:fiber_services/fiber_services.dart';

import '../../gen/events/events.g.dart';

part '../../gen/analytika/device/device_service.g.dart';
part '../../gen/events/device/device_service.g.dart';
part '../../gen/log/device/device_service.g.dart';

final PreferenceInt _launches = PreferenceInt(key: 'launches', min: 0);
final PreferenceStringOrNull _lastVersion = PreferenceStringOrNull('last_version');

@Log(tag: 'device')
abstract final class DeviceLogs {
  @InfoLog('Launch {launches} of version {version}.')
  void launched({required int launches, required String version});

  @InfoLog('Updated from {previous} to {version}.')
  void updated({required String previous, required String version});

  @WarningLog('The system is short of memory: {pressure}.')
  void memoryPressured({required MemoryPressure pressure});

  @WarningLog('The device heats up: {state}.')
  void heated({required ThermalState state});

  @InfoLog('Notifications answered: {status}.')
  void notificationsAnswered({required PermissionStatus status});
}

@Analytics(tag: 'device')
abstract final class DeviceAnalytics {
  @Track()
  void launched({required bool isUpdate});

  @Track()
  void notificationsAnswered({required PermissionStatus status});

  @Track()
  void shaken();
}

@Event('device_woke')
final class DeviceWoke {
  const DeviceWoke();
}

/// The device the app runs on, as the screens show it: network, battery, storage, memory, heat and region.
abstract interface class DeviceService {
  /// The network, null where the system does not report it.
  Observable<DeviceNetwork?> get network;

  /// The battery, null on a device without one and on the web.
  Observable<DeviceBattery?> get battery;

  /// The storage left to the app, null before the first read.
  Observable<DeviceStorage?> get storage;

  /// The memory of the device and the last warning of the system, null where it is not reported.
  Observable<DeviceMemory?> get memory;

  /// How hot the device runs, null where the system does not tell.
  Observable<ThermalState?> get thermal;

  /// The time zone and the measurement system of the user.
  Observable<DeviceRegion?> get region;

  /// The name and the version of the app.
  Observable<AppInfo?> get app;

  /// The maker, the model and the system of the device.
  Observable<DeviceHardware?> get hardware;

  /// Whether the app may show notifications, and whether the user was asked.
  Observable<PermissionStatus> get notifications;

  /// Whether the screen should say why it shows notifications before it asks.
  Observable<bool> get isNotificationsRationaleNeeded;

  /// Whether the user shook the phone to send feedback, until the screen dismisses it.
  Observable<bool> get isFeedbackAsked;

  /// How many times the app was launched, this one included.
  Observable<int> get launches;

  /// Asks the user to allow notifications, and gives the answer.
  Future<PermissionStatus> allowNotifications();

  /// Shows the settings of the notifications of the app, for a user who refused them for good.
  Future<void> showNotificationSettings();

  /// Hides the feedback asked by a shake.
  void dismissFeedback();
}

@Service(order: -1)
final class DeviceServiceImpl extends ServiceImpl implements DeviceService {
  final ObservableBoolean _isFeedbackAsked = ObservableBoolean();

  @override
  Observable<DeviceNetwork?> get network => readNetwork();

  @override
  Observable<DeviceBattery?> get battery => readBattery();

  @override
  Observable<DeviceStorage?> get storage => readStorage();

  @override
  Observable<DeviceMemory?> get memory => readMemory();

  @override
  Observable<ThermalState?> get thermal => readThermal();

  @override
  Observable<DeviceRegion?> get region => readRegion();

  @override
  Observable<AppInfo?> get app => readApp();

  @override
  Observable<DeviceHardware?> get hardware => readHardware();

  @override
  Observable<PermissionStatus> get notifications => readNotifications();

  @override
  Observable<bool> get isNotificationsRationaleNeeded => readNotificationsRationale();

  @override
  Observable<bool> get isFeedbackAsked => _isFeedbackAsked.observable();

  @override
  Observable<int> get launches => _launches.observable();

  @override
  Future<PermissionStatus> allowNotifications() async {
    final status = await requestNotifications();
    trackNotificationsAnswered(status);
    return status;
  }

  @override
  Future<void> showNotificationSettings() => openNotificationSettings();

  @override
  void dismissFeedback() => _isFeedbackAsked.set(false);

  @override
  Future<void> initialize() async {
    await countLaunch();
    listenToShakes();
    listenToWakes();
    listenToMemory();
    listenToThermal();
  }
}

extension on DeviceServiceImpl {
  Observable<DeviceNetwork?> readNetwork() => daemon.network;

  Observable<DeviceBattery?> readBattery() => daemon.battery;

  Observable<DeviceStorage?> readStorage() => daemon.storage;

  Observable<DeviceMemory?> readMemory() => daemon.memory;

  Observable<ThermalState?> readThermal() => daemon.thermal;

  Observable<DeviceRegion?> readRegion() => daemon.region;

  Observable<AppInfo?> readApp() => daemon.app;

  Observable<DeviceHardware?> readHardware() => daemon.hardware;

  Observable<PermissionStatus> readNotifications() => permissions.notifications.status;

  Observable<bool> readNotificationsRationale() => permissions.notifications.isRationaleNeeded;

  Future<PermissionStatus> requestNotifications() => permissions.notifications.request();

  void trackNotificationsAnswered(PermissionStatus status) {
    log.device.notificationsAnswered(status: status);
    analytika.device.notificationsAnswered(status: status);
  }

  Future<bool> openNotificationSettings() => permissions.notifications.openSettings();

  Future<void> countLaunch() async {
    await _launches.update((count) => count + 1);
    final version = (await daemon.app.read())?.version ?? 'unknown';
    final previous = _lastVersion.value;
    await _lastVersion.set(version);
    log.device.launched(launches: _launches.value, version: version);
    final isUpdate = previous != null && previous != version;
    if (isUpdate) log.device.updated(previous: previous, version: version);
    analytika.device.launched(isUpdate: isUpdate);
  }

  void listenToShakes() => daemon.shakes.stream.where((_) => isInitialized.value).listen((_) {
    _isFeedbackAsked.set(true);
    analytika.device.shaken();
  });

  void listenToWakes() => daemon.wakes.stream
      .where((_) => isInitialized.value)
      .listen((_) => events.device.deviceWoke.send(const DeviceWoke()));

  void listenToMemory() => daemon.memory.stream.where((_) => isInitialized.value).listen((reading) {
    final pressure = reading.pressure;
    if (pressure != null && pressure != MemoryPressure.normal) log.device.memoryPressured(pressure: pressure);
  });

  void listenToThermal() => daemon.thermal.stream.where((_) => isInitialized.value).listen((state) {
    if (state.isHot) log.device.heated(state: state);
  });
}
