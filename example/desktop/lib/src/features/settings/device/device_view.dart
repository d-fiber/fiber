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

import '../../../../gen/app/strings.g.dart';
import '../../../../gen/widgets/widgets.g.dart';
import '../../../common/widgets/page_body.dart';
import '../../../common/widgets/section_header.dart';
import '../../../common/widgets/value_tile.dart';
import 'device_provider.dart';
import 'widgets/feedback_banner.dart';
import 'widgets/notifications_tile.dart';

@NavigatorView(name: 'device')
final class DeviceView extends StatelessWidget {
  const DeviceView({super.key});

  @override
  Widget build(BuildContext context) {
    return Provider(
      create: (_) => DeviceProvider(),
      builder: (_, _, _) {
        return Scaffold(
          appBar: AppBar(title: Text.title3(data: S.device.title)),
          body: PageBody(
            child: ListView(
              children: [
                ProviderBuilder<DeviceProvider>(
                  select: (provider) => provider.state.isFeedbackAsked,
                  builder: (provider) {
                    return provider.state.isFeedbackAsked
                        ? FeedbackBanner(onDismiss: provider.dismissFeedback)
                        : const SizedBox.shrink();
                  },
                ),
                SectionHeader(text: S.device.now),
                ProviderBuilder<DeviceProvider>(
                  select: (provider) => provider.state.networkText,
                  builder: (provider) {
                    return ValueTile(
                      leading: const Icon.wifi(),
                      label: S.device.network,
                      value: provider.state.networkText,
                    );
                  },
                ),
                ProviderBuilder<DeviceProvider>(
                  select: (provider) => provider.state.batteryText,
                  builder: (provider) {
                    return ValueTile(
                      leading: const Icon.battery75Percent(),
                      label: S.device.battery,
                      value: provider.state.batteryText,
                    );
                  },
                ),
                ProviderBuilder<DeviceProvider>(
                  select: (provider) => provider.state.thermalText,
                  builder: (provider) {
                    return ValueTile(
                      leading: const Icon.sunMax(),
                      label: S.device.thermal,
                      value: provider.state.thermalText,
                    );
                  },
                ),
                ProviderBuilder<DeviceProvider>(
                  select: (provider) => provider.state.memoryText,
                  builder: (provider) {
                    return ValueTile(
                      leading: const Icon.squareGrid2x2(),
                      label: S.device.memory,
                      value: provider.state.memoryText,
                    );
                  },
                ),
                SectionHeader(text: S.device.app),
                ProviderBuilder<DeviceProvider>(
                  select: (provider) => provider.state.appText,
                  builder: (provider) {
                    return ValueTile(label: S.device.version, value: provider.state.appText);
                  },
                ),
                ProviderBuilder<DeviceProvider>(
                  select: (provider) => provider.state.launchesText,
                  builder: (provider) {
                    return ValueTile(label: S.device.launches, value: provider.state.launchesText);
                  },
                ),
                ProviderBuilder<DeviceProvider>(
                  select: (provider) => [
                    provider.state.notificationsText,
                    provider.state.isNotificationsAskable,
                    provider.state.isNotificationsBlocked,
                    provider.state.isNotificationsRationaleNeeded,
                  ],
                  builder: (provider) {
                    return NotificationsTile(
                      status: provider.state.notificationsText,
                      isAskable: provider.state.isNotificationsAskable,
                      isBlocked: provider.state.isNotificationsBlocked,
                      isRationaleNeeded: provider.state.isNotificationsRationaleNeeded,
                      onAllow: provider.allowNotifications,
                      onOpenSettings: provider.showNotificationSettings,
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
