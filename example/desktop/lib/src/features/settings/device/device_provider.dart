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

import 'package:fiber_app/desktop.dart';
import 'package:services/services.dart';

import '../../../../gen/app/strings.g.dart';

part '../../../../gen/log/settings/device/device_provider.g.dart';

enum DeviceAction {
  allowNotifications(AnalytikaId('allow_notifications')),
  notificationSettings(AnalytikaId('notification_settings')),
  dismissFeedback(AnalytikaId('dismiss_feedback'));

  final AnalytikaId analytikaId;

  const DeviceAction(this.analytikaId);
}

@Log(tag: 'device_settings')
abstract final class DeviceSettingsLogs {
  @InfoLog('Notifications asked from the settings: {status}.')
  void notificationsAsked({required PermissionStatus status});

  @InfoLog('Feedback dismissed.')
  void feedbackDismissed();
}

final class DeviceState {
  DeviceNetwork? _network;
  DeviceBattery? _battery;
  ThermalState? _thermal;
  DeviceMemory? _memory;
  AppInfo? _app;
  int launches;
  PermissionStatus notifications;
  bool isNotificationsRationaleNeeded;
  bool isFeedbackAsked;

  DeviceState({
    required this._network,
    required this._battery,
    required this._thermal,
    required this._memory,
    required this._app,
    required this.launches,
    required this.notifications,
    required this.isNotificationsRationaleNeeded,
    required this.isFeedbackAsked,
  });
}

final class DeviceProvider extends ProviderNotifier<DeviceState> {
  final _device = Services.device.device;

  DeviceProvider()
    : super(
        DeviceState(
          network: Services.device.device.network.value,
          battery: Services.device.device.battery.value,
          thermal: Services.device.device.thermal.value,
          memory: Services.device.device.memory.value,
          app: Services.device.device.app.value,
          launches: Services.device.device.launches.value,
          notifications: Services.device.device.notifications.value,
          isNotificationsRationaleNeeded: Services.device.device.isNotificationsRationaleNeeded.value,
          isFeedbackAsked: Services.device.device.isFeedbackAsked.value,
        ),
      ) {
    _device.network.stream.listen(_onNetwork).store(this);
    _device.battery.stream.listen(_onBattery).store(this);
    _device.thermal.stream.listen(_onThermal).store(this);
    _device.memory.stream.listen(_onMemory).store(this);
    _device.app.stream.listen(_onApp).store(this);
    _device.launches.stream.listen(_onLaunches).store(this);
    _device.notifications.stream.listen(_onNotifications).store(this);
    _device.isNotificationsRationaleNeeded.stream.listen(_onRationale).store(this);
    _device.isFeedbackAsked.stream.listen(_onFeedbackAsked).store(this);
  }

  Future<void> allowNotifications() async {
    final status = await _device.allowNotifications();
    log.deviceSettings.notificationsAsked(status: status);
  }

  Future<void> showNotificationSettings() => _device.showNotificationSettings();

  void dismissFeedback() {
    log.deviceSettings.feedbackDismissed();
    _device.dismissFeedback();
  }

  void _onNetwork(DeviceNetwork? network) {
    if (network == state._network) return;
    state._network = network;
    notifyListeners();
  }

  void _onBattery(DeviceBattery? battery) {
    if (battery == state._battery) return;
    state._battery = battery;
    notifyListeners();
  }

  void _onThermal(ThermalState? thermal) {
    if (thermal == state._thermal) return;
    state._thermal = thermal;
    notifyListeners();
  }

  void _onMemory(DeviceMemory? memory) {
    if (memory == state._memory) return;
    state._memory = memory;
    notifyListeners();
  }

  void _onApp(AppInfo? app) {
    if (app == state._app) return;
    state._app = app;
    notifyListeners();
  }

  void _onLaunches(int launches) {
    if (launches == state.launches) return;
    state.launches = launches;
    notifyListeners();
  }

  void _onNotifications(PermissionStatus status) {
    if (status == state.notifications) return;
    state.notifications = status;
    notifyListeners();
  }

  void _onRationale(bool isNeeded) {
    if (isNeeded == state.isNotificationsRationaleNeeded) return;
    state.isNotificationsRationaleNeeded = isNeeded;
    notifyListeners();
  }

  void _onFeedbackAsked(bool isAsked) {
    if (isAsked == state.isFeedbackAsked) return;
    state.isFeedbackAsked = isAsked;
    notifyListeners();
  }
}

extension DeviceStateExtension on DeviceState {
  String get networkText {
    final network = _network;
    if (network == null) return S.device.unknown;
    if (!network.isOnline) return S.device.offline;
    final kind = network.isWifi
        ? S.device.wifi
        : network.isCellular
        ? S.device.cellular
        : S.device.otherNetwork;
    return network.isMetered == true ? '$kind · ${S.device.metered}' : kind;
  }

  String get batteryText {
    final battery = _battery;
    if (battery == null || !battery.isBatteryPresent) return S.device.noBattery;
    final level = battery.level;
    return [
      if (level != null) Format.number.percent(ratio: level / 100),
      if (battery.isPluggedIn) S.device.charging,
      if (battery.isPowerSaving) S.device.powerSaving,
    ].join(' · ');
  }

  String get thermalText => switch (_thermal) {
    null || ThermalState.unknown => S.device.unknown,
    ThermalState.nominal => S.device.thermalNominal,
    ThermalState.fair => S.device.thermalFair,
    ThermalState.serious => S.device.thermalSerious,
    ThermalState.critical => S.device.thermalCritical,
  };

  String get memoryText {
    final memory = _memory;
    if (memory == null) return S.device.unknown;
    final total = Format.unit.fileSize(size: DataSize.bytes(memory.totalBytes));
    final available = memory.availableBytes;
    return available == null
        ? total
        : '${Format.unit.fileSize(size: DataSize.bytes(available))} ${S.device.free} / $total';
  }

  String get launchesText => Format.number.integer(launches);

  String get appText {
    final app = _app;
    return app == null ? S.device.unknown : '${app.name} ${app.fullVersion}';
  }

  String get notificationsText => switch (notifications) {
    PermissionStatus.granted || PermissionStatus.limited || PermissionStatus.provisional => S.device.allowed,
    PermissionStatus.denied => S.device.denied,
    PermissionStatus.permanentlyDenied => S.device.blocked,
    PermissionStatus.restricted || PermissionStatus.unavailable => S.device.restricted,
    PermissionStatus.notDetermined => S.device.notAsked,
  };

  bool get isNotificationsAskable => notifications.isAskable;

  bool get isNotificationsBlocked => notifications == PermissionStatus.permanentlyDenied;
}
