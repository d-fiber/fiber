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
import '../task_form_provider.dart';

final class DueControl extends StatelessWidget {
  final TaskDue? due;
  final String? dueText;
  final void Function(TaskDue due) onSelected;

  const DueControl({required this.due, required this.dueText, required this.onSelected, super.key});

  @override
  Widget build(BuildContext context) {
    final text = dueText;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: Theme.spacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedControl.standard(
            semanticLabel: S.taskForm.due,
            segments: TaskDue.values.map((due) => Segment(label: _labelOf(due))).toList(),
            selectedIndex: due?.index,
            onSelected: (index) => onSelected(TaskDue.values[index]),
          ),
          if (text != null) ...[const Gap.extraSmall(), Text.caption1(data: text, color: Theme.colors.text.secondary)],
        ],
      ),
    );
  }

  static String _labelOf(TaskDue due) => switch (due) {
    TaskDue.none => S.taskForm.dueNone,
    TaskDue.today => S.taskForm.dueToday,
    TaskDue.tomorrow => S.taskForm.dueTomorrow,
    TaskDue.nextWeek => S.taskForm.dueNextWeek,
  };
}
