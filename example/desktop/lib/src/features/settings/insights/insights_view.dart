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
import '../../../common/widgets/value_tile.dart';
import 'insights_provider.dart';
import 'widgets/calls_section.dart';
import 'widgets/crash_section.dart';

@NavigatorView(name: 'insights')
final class InsightsView extends StatelessWidget {
  const InsightsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Provider(
      create: (_) => InsightsProvider(),
      builder: (_, provider, _) {
        return Scaffold(
          appBar: AppBar(title: Text.title3(data: S.insights.title)),
          body: PageBody(
            child: ListView(
              children: [
                SectionHeader(text: S.insights.usage),
                ProviderBuilder<InsightsProvider>(
                  select: (provider) => provider.state.sessionsText,
                  builder: (provider) {
                    return ValueTile(label: S.insights.sessions, value: provider.state.sessionsText);
                  },
                ),
                ProviderBuilder<InsightsProvider>(
                  select: (provider) => provider.state.completionText,
                  builder: (provider) {
                    return ValueTile(label: S.insights.funnel, value: provider.state.completionText);
                  },
                ),
                ProviderBuilder<InsightsProvider>(
                  select: (provider) => provider.state.timeToFirstCompletionText,
                  builder: (provider) {
                    return ValueTile(
                      label: S.insights.firstCompletion,
                      value: provider.state.timeToFirstCompletionText,
                    );
                  },
                ),
                ProviderBuilder<InsightsProvider>(
                  select: (provider) => provider.state.slowestCalls,
                  builder: (provider) {
                    return CallsSection(title: S.insights.slowest, calls: provider.state.slowestCalls);
                  },
                ),
                ProviderBuilder<InsightsProvider>(
                  select: (provider) => provider.state.failedCalls,
                  builder: (provider) {
                    return CallsSection(title: S.insights.failed, calls: provider.state.failedCalls);
                  },
                ),
                ProviderBuilder<InsightsProvider>(
                  select: (provider) => provider.state.crashes,
                  builder: (provider) {
                    return CrashSection(crashes: provider.state.crashes);
                  },
                ),
                ProviderBuilder<InsightsProvider>(
                  select: (provider) => provider.state.clearedText,
                  builder: (provider) {
                    final text = provider.state.clearedText;
                    return text == null ? const SizedBox.shrink() : ListTile(title: Text.caption1(data: text));
                  },
                ),
                Padding(
                  padding: EdgeInsets.all(Theme.spacing.medium),
                  child: Tracked(
                    id: const AnalytikaId('clear_insights'),
                    child: Button.secondary(label: S.insights.clear, onTap: provider.clear),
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
