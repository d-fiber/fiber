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

import 'package:fiber_app/fiber_app.dart';

import '../../../../gen/app/strings.g.dart';
import '../../../../gen/widgets/widgets.g.dart';
import '../../../common/theme/theme.dart';
import '../../../common/widgets/page_body.dart';
import 'add_task_provider.dart';

@NavigatorView(name: 'addTask')
final class AddTaskView extends StatelessWidget {
  const AddTaskView({super.key});

  @override
  Widget build(BuildContext context) {
    return Provider(
      create: (_) => AddTaskProvider(),
      builder: (context, provider, _) {
        return Scaffold(
          appBar: AppBar(title: Text.title3(S.add.title)),
          body: PageBody(
            child: ListView(
              padding: EdgeInsets.all(Theme.spacing.medium),
              children: [
                ProviderBuilder<AddTaskProvider>(
                  select: (provider) => provider.state.titleError,
                  builder: (provider) {
                    return TextField(
                      key: const ValueKey<String>('title'),
                      autofocus: true,
                      decoration: InputDecoration(labelText: S.add.name, errorText: provider.state.titleError),
                      onChanged: provider.setTitle,
                      onSubmitted: (_) => provider.save(context),
                    );
                  },
                ),
                const Gap.medium(),
                ProviderBuilder<AddTaskProvider>(
                  select: (provider) => [provider.state.costError, provider.currency],
                  builder: (provider) {
                    return TextField(
                      key: const ValueKey<String>('cost'),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: S.add.cost,
                        suffixText: Format.currency.symbol(provider.currency),
                        errorText: provider.state.costError,
                      ),
                      onChanged: provider.setCost,
                      onSubmitted: (_) => provider.save(context),
                    );
                  },
                ),
                const Gap.large(),
                Tracked(
                  id: const AnalytikaId('save_task'),
                  child: FilledButton(
                    onPressed: () => provider.save(context),
                    child: Text.body1Strong(S.add.save, color: Theme.colors.action.onPrimary),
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
