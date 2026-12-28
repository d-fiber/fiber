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

final class TotalTile extends StatelessWidget {
  final Money openTotal;
  final Money budget;
  final bool isOverBudget;
  final int completedThisWeek;

  const TotalTile({
    required this.openTotal,
    required this.budget,
    required this.isOverBudget,
    required this.completedThisWeek,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final flip = IconAnimation.flip(Theme.durations.normal);
    return ListTile(
      leading: isOverBudget
          ? Icon.exclamationmarkCircle(color: Theme.colors.feedback.error, animation: flip, animateOn: isOverBudget)
          : Icon.checkmarkCircle(color: Theme.colors.feedback.success, animation: flip, animateOn: isOverBudget),
      title: Text.body1(
        data: '${S.tasks.openTotal}: ${Format.currency.format(money: openTotal)}',
        color: isOverBudget ? Theme.colors.feedback.error : Theme.colors.text.primary,
      ),
      subtitle: Text.caption1(
        data:
            '${S.tasks.budget}: ${Format.currency.format(money: budget)} · '
            '${S.tasks.doneThisWeek}: $completedThisWeek',
        color: Theme.colors.text.secondary,
      ),
      trailing: isOverBudget ? Text.caption1Strong(data: S.tasks.overBudget, color: Theme.colors.feedback.error) : null,
    );
  }
}
