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
import '../tasks_provider.dart';

final class RecentSearches extends StatelessWidget {
  final List<String> searches;
  final void Function(String text) onSearch;
  final VoidCallback onClear;

  const RecentSearches({required this.searches, required this.onSearch, required this.onClear, super.key});

  @override
  Widget build(BuildContext context) {
    if (searches.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: Theme.sizes.control.medium,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: Theme.spacing.medium),
        itemCount: searches.length + 1,
        itemBuilder: (_, index) {
          if (index == searches.length) {
            return Tracked(
              id: TasksAction.clearRecentSearches.analytikaId,
              child: Button.text(label: S.tasks.clearRecent, onTap: onClear),
            );
          }
          final text = searches[index];
          return Padding(
            padding: EdgeInsets.only(right: Theme.spacing.extraSmall),
            child: Button.secondary(
              key: ValueKey<String>('recent:$text'),
              label: text,
              leading: const Icon.clock(),
              onTap: () => onSearch(text),
            ),
          );
        },
      ),
    );
  }
}
