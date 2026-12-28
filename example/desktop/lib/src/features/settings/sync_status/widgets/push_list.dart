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

import '../../../../../gen/app/strings.g.dart';
import '../../../../../gen/theme/theme.g.dart';
import '../../../../../gen/widgets/widgets.g.dart';
import '../../../../common/widgets/section_header.dart';
import '../sync_status_provider.dart';

final class PushList extends StatelessWidget {
  final String title;
  final List<PushLine> pushes;

  const PushList({required this.title, required this.pushes, super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(text: '$title (${pushes.length})'),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: pushes.length,
          itemBuilder: (_, index) {
            final push = pushes[index];
            final error = push.error;
            return ListTile(
              leading: error == null
                  ? Icon.clock(color: Theme.colors.text.secondary)
                  : Icon.exclamationmarkCircle(color: Theme.colors.feedback.error),
              title: Text.caption1(data: '${S.syncStatus.queuedAt} ${Format.date.time(push.queuedAt.toLocal())}'),
              subtitle: Text.caption1(
                data: [
                  '${S.syncStatus.attempts}: ${push.attempts}/${push.maxAttempts}',
                  if (error == null) '${S.syncStatus.nextTry} ${Format.date.time(push.nextRunAt.toLocal())}',
                  ?error,
                ].join(' · '),
                color: Theme.colors.text.secondary,
              ),
            );
          },
        ),
      ],
    );
  }
}
