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

import '../../../../gen/app/strings.g.dart';
import '../../../../gen/theme/theme.g.dart';
import '../../../../gen/widgets/widgets.g.dart';
import '../../../common/widgets/page_body.dart';
import '../../../common/widgets/project_chips.dart';
import '../../../common/widgets/section_header.dart';
import 'task_form_provider.dart';
import 'widgets/due_control.dart';
import 'widgets/priority_control.dart';

@NavigatorView(name: 'task_form')
final class TaskFormView extends StatelessWidget {
  final TaskId? taskId;

  const TaskFormView({super.key, this.taskId});

  @override
  Widget build(BuildContext context) {
    return Provider(
      create: (_) => TaskFormProvider(taskId: taskId),
      builder: (context, provider, _) {
        return Scaffold(
          appBar: AppBar(
            title: ProviderBuilder<TaskFormProvider>(
              select: (provider) => provider.state.screenTitle,
              builder: (provider) {
                return Text.title3(data: provider.state.screenTitle);
              },
            ),
            actions: [
              Tracked(
                id: const AnalytikaId('save_task'),
                child: Button.text(label: S.taskForm.save, onTap: () => provider.save(context)),
              ),
            ],
          ),
          body: PageBody(
            child: ListView(
              padding: EdgeInsets.symmetric(vertical: Theme.spacing.medium),
              children: [
                ProviderBuilder<TaskFormProvider>(
                  select: (provider) => provider.state.titleError,
                  builder: (provider) {
                    return Padding(
                      padding: EdgeInsets.symmetric(horizontal: Theme.spacing.medium),
                      child: TextField(
                        key: const ValueKey<String>('title'),
                        controller: provider.titleController,
                        autofocus: !provider.isEdit,
                        decoration: InputDecoration(labelText: S.taskForm.name, errorText: provider.state.titleError),
                        onChanged: provider.setTitle,
                        onSubmitted: (_) => provider.save(context),
                      ),
                    );
                  },
                ),
                const Gap.medium(),
                ProviderBuilder<TaskFormProvider>(
                  select: (provider) => [provider.state.costError, provider.currency],
                  builder: (provider) {
                    return Padding(
                      padding: EdgeInsets.symmetric(horizontal: Theme.spacing.medium),
                      child: TextField(
                        key: const ValueKey<String>('cost'),
                        controller: provider.costController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: S.taskForm.cost,
                          suffixText: Format.currency.symbol(provider.currency),
                          errorText: provider.state.costError,
                        ),
                        onChanged: provider.setCost,
                        onSubmitted: (_) => provider.save(context),
                      ),
                    );
                  },
                ),
                const Gap.medium(),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: Theme.spacing.medium),
                  child: TextField(
                    key: const ValueKey<String>('note'),
                    controller: provider.noteController,
                    minLines: 2,
                    maxLines: 4,
                    decoration: InputDecoration(labelText: S.taskForm.note),
                  ),
                ),
                const Gap.large(),
                SectionHeader(text: S.common.priority),
                ProviderBuilder<TaskFormProvider>(
                  select: (provider) => provider.state.priority,
                  builder: (provider) {
                    return PriorityControl(priority: provider.state.priority, onSelected: provider.setPriority);
                  },
                ),
                const Gap.large(),
                SectionHeader(text: S.taskForm.project),
                ProviderBuilder<TaskFormProvider>(
                  select: (provider) => [provider.state.projects, provider.state.projectId],
                  builder: (provider) {
                    return ProjectChips(
                      projects: provider.state.projects,
                      selected: provider.state.projectId,
                      noneLabel: S.common.none,
                      onSelected: provider.setProject,
                    );
                  },
                ),
                const Gap.large(),
                SectionHeader(text: S.taskForm.due),
                ProviderBuilder<TaskFormProvider>(
                  select: (provider) => [provider.state.due, provider.state.dueText],
                  builder: (provider) {
                    return DueControl(
                      due: provider.state.due,
                      dueText: provider.state.dueText,
                      onSelected: provider.setDue,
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
