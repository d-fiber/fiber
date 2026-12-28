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
import 'backups_provider.dart';
import 'widgets/backup_list.dart';

@NavigatorView(name: 'backups')
final class BackupsView extends StatelessWidget {
  const BackupsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Provider(
      create: (_) => BackupsProvider(),
      builder: (_, _, _) {
        return Scaffold(
          appBar: AppBar(title: Text.title3(data: S.backups.title)),
          body: PageBody(
            child: Column(
              children: [
                ProviderBuilder<BackupsProvider>(
                  select: (provider) => [provider.state.lastBackupText, provider.state.isBackingUp],
                  builder: (provider) {
                    return ListTile(
                      leading: provider.state.isBackingUp
                          ? Spinner.standard(semanticLabel: S.backups.checking)
                          : const Icon.shield(),
                      title: Text.body1(data: provider.state.lastBackupText),
                    );
                  },
                ),
                ProviderBuilder<BackupsProvider>(
                  select: (provider) => [provider.state.noticeText, provider.state.isNoticeBad],
                  builder: (provider) {
                    final text = provider.state.noticeText;
                    if (text == null) return const SizedBox.shrink();
                    return ListTile(
                      leading: provider.state.isNoticeBad
                          ? Icon.exclamationmarkTriangle(color: Theme.colors.feedback.error)
                          : Icon.infoCircle(color: Theme.colors.feedback.info),
                      title: Text.caption1(data: text),
                    );
                  },
                ),
                ProviderBuilder<BackupsProvider>(
                  select: (provider) => provider.onBackUp,
                  builder: (provider) {
                    return Padding(
                      padding: EdgeInsets.symmetric(horizontal: Theme.spacing.medium),
                      child: Tracked(
                        id: BackupsAction.backUp.analytikaId,
                        child: Button.primary(label: S.backups.backUp, onTap: provider.onBackUp),
                      ),
                    );
                  },
                ),
                ProviderBuilder<BackupsProvider>(
                  select: (provider) => [provider.state.backupsKeptText, provider.onKeepFewer, provider.onKeepMore],
                  builder: (provider) {
                    return ListTile(
                      title: Text.body1(data: S.backups.kept),
                      subtitle: Text.caption1(data: provider.state.backupsKeptText, color: Theme.colors.text.secondary),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton.plain(
                            icon: const Icon.minus(),
                            tooltip: S.backups.keepFewer,
                            onTap: provider.onKeepFewer,
                          ),
                          IconButton.plain(
                            icon: const Icon.plus(),
                            tooltip: S.backups.keepMore,
                            onTap: provider.onKeepMore,
                          ),
                        ],
                      ),
                    );
                  },
                ),
                SectionHeader(text: S.backups.list),
                Expanded(
                  child: ProviderBuilder<BackupsProvider>(
                    select: (provider) => provider.state.backups,
                    builder: (provider) {
                      return BackupList(
                        backups: provider.state.backups,
                        onRestore: provider.restore,
                        onDelete: provider.delete,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
