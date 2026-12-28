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
import '../../../common/widgets/project_chips.dart';
import 'tasks_provider.dart';
import 'widgets/recent_searches.dart';
import 'widgets/search_field.dart';
import 'widgets/sort_control.dart';
import 'widgets/task_list.dart';
import 'widgets/total_tile.dart';
import 'widgets/undo_banner.dart';

@NavigatorView(name: 'tasks', isInitial: true)
final class TasksView extends StatelessWidget {
  const TasksView({super.key});

  @override
  Widget build(BuildContext context) {
    return Provider(
      create: (_) => TasksProvider(),
      builder: (context, provider, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text.title3(data: S.common.tasks),
            actions: [
              Tracked(
                id: TasksAction.openSettings.analytikaId,
                child: IconButton.plain(
                  icon: const Icon.gear(),
                  tooltip: S.common.settings,
                  onTap: () => provider.openSettings(context),
                ),
              ),
            ],
          ),
          body: PageBody(
            child: Column(
              children: [
                ProviderBuilder<TasksProvider>(
                  select: (provider) => [
                    provider.state.openTotal,
                    provider.state.budget,
                    provider.state.isOverBudget,
                    provider.state.completedThisWeek,
                  ],
                  builder: (provider) {
                    return TotalTile(
                      openTotal: provider.state.openTotal,
                      budget: provider.state.budget,
                      isOverBudget: provider.state.isOverBudget,
                      completedThisWeek: provider.state.completedThisWeek,
                    );
                  },
                ),
                ProviderBuilder<TasksProvider>(
                  select: (provider) => provider.state.isSearching,
                  builder: (provider) {
                    return SearchField(
                      controller: provider.searchController,
                      isSearching: provider.state.isSearching,
                      onSearch: provider.search,
                      onClear: provider.clearSearch,
                    );
                  },
                ),
                const Gap.extraSmall(),
                ProviderBuilder<TasksProvider>(
                  select: (provider) => provider.state.recentSearches,
                  builder: (provider) {
                    return RecentSearches(
                      searches: provider.state.recentSearches,
                      onSearch: provider.searchRecent,
                      onClear: provider.clearRecentSearches,
                    );
                  },
                ),
                ProviderBuilder<TasksProvider>(
                  select: (provider) => [provider.state.projects, provider.state.projectFilter],
                  builder: (provider) {
                    return ProjectChips(
                      projects: provider.state.projects,
                      selected: provider.state.projectFilter,
                      noneLabel: S.tasks.allProjects,
                      onSelected: provider.filterProject,
                    );
                  },
                ),
                const Gap.extraSmall(),
                ProviderBuilder<TasksProvider>(
                  select: (provider) => provider.state.sort,
                  builder: (provider) {
                    return SortControl(sort: provider.state.sort, onSort: provider.setSort);
                  },
                ),
                ProviderBuilder<TasksProvider>(
                  select: (provider) => provider.state.isDoneShown,
                  builder: (provider) {
                    return Padding(
                      padding: EdgeInsets.symmetric(horizontal: Theme.spacing.medium),
                      child: Row(
                        children: [
                          Expanded(child: Text.body1(data: S.tasks.showDone)),
                          Switch.standard(
                            isOn: provider.state.isDoneShown,
                            onChanged: provider.setDoneShown,
                            semanticLabel: S.tasks.showDone,
                          ),
                        ],
                      ),
                    );
                  },
                ),
                ProviderBuilder<TasksProvider>(
                  select: (provider) => provider.state.lastTrashed,
                  builder: (provider) {
                    return UndoBanner(trashed: provider.state.lastTrashed, onUndo: provider.undo);
                  },
                ),
                Expanded(
                  child: ProviderBuilder<TasksProvider>(
                    select: (provider) => [provider.state.visibleTasks, provider.state.projects, provider.state.query],
                    builder: (provider) {
                      return TaskList(
                        tasks: provider.state.visibleTasks,
                        projects: provider.state.projects,
                        emptyText: provider.state.query.isEmpty ? S.tasks.empty : S.tasks.noMatch,
                        onToggle: provider.toggle,
                        onEdit: (task) => provider.editTask(context: context, task: task),
                        onRemove: provider.remove,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          floatingActionButton: Tracked(
            id: TasksAction.addTask.analytikaId,
            child: IconButton.filled(
              icon: const Icon.add(),
              tooltip: S.tasks.add,
              onTap: () => provider.showAddTask(context),
            ),
          ),
        );
      },
    );
  }
}
