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
import '../../../../common/widgets/section_header.dart';

final class CallsSection extends StatelessWidget {
  final String title;
  final List<ServiceCall> calls;

  const CallsSection({required this.title, required this.calls, super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(text: '$title (${calls.length})'),
        if (calls.isEmpty)
          ListTile(
            title: Text.caption1(data: S.insights.noCalls, color: Theme.colors.text.secondary),
          ),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: calls.length,
          itemBuilder: (_, index) {
            final call = calls[index];
            final error = call.errorType;
            return ListTile(
              title: Text.caption1(data: '${call.service}.${call.method}'),
              subtitle: Text.caption1(
                data: [
                  '${Format.number.integer(call.duration.inMilliseconds)} ${S.insights.milliseconds}',
                  Format.date.time(call.startedAt.toLocal()),
                  ?error,
                ].join(' · '),
                color: error == null ? Theme.colors.text.secondary : Theme.colors.feedback.error,
              ),
            );
          },
        ),
      ],
    );
  }
}
