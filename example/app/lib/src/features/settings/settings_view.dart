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

import 'package:fiber_app/fiber_app.dart';

import '../../../gen/strings.g.dart';
import 'settings_provider.dart';
import 'widgets/sync_result_tile.dart';

@NavigatorView(name: 'settings')
final class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Provider(
      create: (_) => SettingsProvider(),
      builder: (_, _, _) {
        return Scaffold(
          appBar: AppBar(title: Text(S.common.settings)),
          body: ListView(
            children: [
              ProviderBuilder<SettingsProvider>(
                select: (provider) => provider.state.lastSyncedText,
                builder: (provider) {
                  return ListTile(title: Text(provider.state.lastSyncedText));
                },
              ),
              ProviderBuilder<SettingsProvider>(
                select: (provider) => provider.state.lastResult,
                builder: (provider) {
                  return SyncResultTile(result: provider.state.lastResult);
                },
              ),
              ProviderBuilder<SettingsProvider>(
                select: (provider) => provider.onSyncNow,
                builder: (provider) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Tracked(
                      id: const AnalytikaId('sync_now'),
                      child: FilledButton(
                        onPressed: provider.onSyncNow,
                        child: Text(S.settings.syncNow),
                      ),
                    ),
                  );
                },
              ),
              ProviderBuilder<SettingsProvider>(
                select: (provider) => provider.state.syncOnMeteredNetwork,
                builder: (provider) {
                  return SwitchListTile(
                    title: Text(S.settings.syncOnMetered),
                    value: provider.state.syncOnMeteredNetwork,
                    onChanged: (isAllowed) =>
                        provider.setSyncOnMeteredNetwork(isAllowed),
                  );
                },
              ),
              ProviderBuilder<SettingsProvider>(
                select: (provider) => provider.state.isAnalyticsShared,
                builder: (provider) {
                  return SwitchListTile(
                    title: Text(S.settings.analytics),
                    value: provider.state.isAnalyticsShared,
                    onChanged: (isShared) =>
                        provider.setAnalyticsShared(isShared),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
