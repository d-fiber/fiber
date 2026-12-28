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

import '../../../../../gen/app/strings.g.dart';
import '../../../../../gen/theme/theme.g.dart';
import '../../../../../gen/widgets/widgets.g.dart';
import '../storage_provider.dart';

final class UsageList extends StatelessWidget {
  final List<MediaUsage> usage;
  final void Function(MediaKind kind) onClear;

  const UsageList({required this.usage, required this.onClear, super.key});

  @override
  Widget build(BuildContext context) {
    if (usage.isEmpty)
      return ListTile(
        title: Text.caption1(data: S.storage.empty, color: Theme.colors.text.secondary),
      );
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: usage.length,
      itemBuilder: (_, index) {
        final kind = usage[index];
        return ListTile(
          key: ValueKey<MediaKind>(kind.kind),
          leading: switch (kind.kind) {
            MediaKind.image => const Icon.photo(),
            MediaKind.video => const Icon.videocam(),
            MediaKind.audio => const Icon.musicNote(),
            MediaKind.document => const Icon.doc(),
            MediaKind.other => const Icon.folder(),
          },
          title: Text.body1(
            data: switch (kind.kind) {
              MediaKind.image => S.storage.images,
              MediaKind.video => S.storage.videos,
              MediaKind.audio => S.storage.audio,
              MediaKind.document => S.storage.documents,
              MediaKind.other => S.storage.other,
            },
          ),
          subtitle: Text.caption1(
            data: '${kind.count} · ${Format.unit.fileSize(size: DataSize.bytes(kind.bytes))}',
            color: Theme.colors.text.secondary,
          ),
          trailing: Tracked(
            id: StorageAction.clearKind.analytikaId,
            child: Button.text(label: S.storage.clear, onTap: kind.bytes == 0 ? null : () => onClear(kind.kind)),
          ),
        );
      },
    );
  }
}
