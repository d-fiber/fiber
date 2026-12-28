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

import 'package:fiber_app/mobile.dart';
import 'package:services/services.dart';

import '../../../../../gen/app/strings.g.dart';
import '../../../../../gen/theme/theme.g.dart';
import '../../../../../gen/widgets/widgets.g.dart';
import '../../../../common/extensions/cost_money.dart';
import '../../../../common/extensions/project_color_theme.dart';
import '../../../../common/extensions/task_labels.dart';
import '../tasks_provider.dart';

final class TaskTile extends StatelessWidget {
  final Task task;
  final Project? project;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  const TaskTile({
    required this.task,
    required this.project,
    required this.onToggle,
    required this.onEdit,
    required this.onRemove,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final flip = IconAnimation.flip(Theme.durations.normal);
    return Pressable(
      onTap: onToggle,
      onLongPress: onEdit,
      child: ListTile(
        leading: task.isDone
            ? Icon.checkmarkCircle(color: Theme.colors.action.primary, animation: flip, animateOn: task.isDone)
            : Icon.circle(color: Theme.colors.text.secondary, animation: flip, animateOn: task.isDone),
        title: Text.body1(data: task.title),
        subtitle: Text.caption1(data: _details(), color: Theme.colors.text.secondary),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (task.priority == TaskPriority.high)
              Icon.flagFill(color: Theme.colors.feedback.error, semanticLabel: task.priority.label),
            if (project case final project?)
              Icon.circleFill(color: project.color.color, size: Theme.sizes.icon.small, semanticLabel: project.name),
            Tracked(
              id: TasksAction.editTask.analytikaId,
              child: IconButton.plain(icon: const Icon.pencil(), tooltip: S.tasks.edit, onTap: onEdit),
            ),
            Bounceable(
              onTap: onRemove,
              child: SizedBox.square(
                dimension: Theme.interaction.minTarget,
                child: Center(child: Icon.trash(semanticLabel: S.tasks.remove)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _details() {
    final due = task.dueAt;
    return [
      Format.currency.format(money: task.cost.toMoney()),
      if (task.priority != TaskPriority.normal) task.priority.label,
      if (due != null) '${S.tasks.due} ${Format.date.dayMonth(due.toLocal())}',
    ].join(' · ');
  }
}
