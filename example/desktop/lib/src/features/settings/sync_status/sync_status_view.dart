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
import '../../../../gen/theme/theme.g.dart';
import '../../../../gen/widgets/widgets.g.dart';
import '../../../common/widgets/page_body.dart';
import '../../../common/widgets/section_header.dart';
import '../../../common/widgets/value_tile.dart';
import 'sync_status_provider.dart';
import 'widgets/push_list.dart';
import 'widgets/sync_result_tile.dart';

@NavigatorView(name: 'sync_status')
final class SyncStatusView extends StatelessWidget {
  const SyncStatusView({super.key});

  @override
  Widget build(BuildContext context) {
    return Provider(
      create: (_) => SyncStatusProvider(),
      builder: (_, _, _) {
        return Scaffold(
          appBar: AppBar(title: Text.title3(data: S.syncStatus.title)),
          body: PageBody(
            child: ListView(
              children: [
                ProviderBuilder<SyncStatusProvider>(
                  select: (provider) => [provider.state.lastSyncedText, provider.state.isSyncing],
                  builder: (provider) {
                    return ListTile(
                      leading: provider.state.isSyncing
                          ? Spinner.standard(semanticLabel: S.syncStatus.syncing)
                          : const Icon.cloud(),
                      title: Text.body1(data: provider.state.lastSyncedText),
                      subtitle: provider.state.isSyncing
                          ? Text.caption1(data: S.syncStatus.syncing, color: Theme.colors.text.secondary)
                          : null,
                    );
                  },
                ),
                ProviderBuilder<SyncStatusProvider>(
                  select: (provider) => provider.state.lastResult,
                  builder: (provider) {
                    return SyncResultTile(result: provider.state.lastResult);
                  },
                ),
                ProviderBuilder<SyncStatusProvider>(
                  select: (provider) => provider.onSyncNow,
                  builder: (provider) {
                    return Padding(
                      padding: EdgeInsets.symmetric(horizontal: Theme.spacing.medium),
                      child: Tracked(
                        id: SyncStatusAction.syncNow.analytikaId,
                        child: Button.primary(label: S.syncStatus.syncNow, onTap: provider.onSyncNow),
                      ),
                    );
                  },
                ),
                SectionHeader(text: S.syncStatus.status),
                ProviderBuilder<SyncStatusProvider>(
                  select: (provider) => provider.state.pendingChangesText,
                  builder: (provider) {
                    return ValueTile(label: S.syncStatus.pendingChanges, value: provider.state.pendingChangesText);
                  },
                ),
                ProviderBuilder<SyncStatusProvider>(
                  select: (provider) => provider.state.sentTasksText,
                  builder: (provider) {
                    return ValueTile(label: S.syncStatus.sent, value: provider.state.sentTasksText);
                  },
                ),
                ProviderBuilder<SyncStatusProvider>(
                  select: (provider) => provider.state.nextSyncText,
                  builder: (provider) {
                    return ValueTile(label: S.syncStatus.nextSync, value: provider.state.nextSyncText);
                  },
                ),
                ProviderBuilder<SyncStatusProvider>(
                  select: (provider) => provider.state.isMeteredSyncAllowed,
                  builder: (provider) {
                    return Padding(
                      padding: EdgeInsets.symmetric(horizontal: Theme.spacing.medium),
                      child: Row(
                        children: [
                          Expanded(child: Text.body1(data: S.syncStatus.syncOnMetered)),
                          Switch.standard(
                            isOn: provider.state.isMeteredSyncAllowed,
                            onChanged: provider.setMeteredSyncAllowed,
                            semanticLabel: S.syncStatus.syncOnMetered,
                          ),
                        ],
                      ),
                    );
                  },
                ),
                ProviderBuilder<SyncStatusProvider>(
                  select: (provider) => provider.state.pendingPushes,
                  builder: (provider) {
                    return PushList(title: S.syncStatus.pendingPushes, pushes: provider.state.pendingPushes);
                  },
                ),
                ProviderBuilder<SyncStatusProvider>(
                  select: (provider) => provider.state.failedPushes,
                  builder: (provider) {
                    return PushList(title: S.syncStatus.failedPushes, pushes: provider.state.failedPushes);
                  },
                ),
                ProviderBuilder<SyncStatusProvider>(
                  select: (provider) => provider.onRetryFailed,
                  builder: (provider) {
                    return Padding(
                      padding: EdgeInsets.all(Theme.spacing.medium),
                      child: Tracked(
                        id: SyncStatusAction.retryFailed.analytikaId,
                        child: Button.secondary(label: S.syncStatus.retryFailed, onTap: provider.onRetryFailed),
                      ),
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
