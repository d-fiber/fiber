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

import 'package:caleb_ci/src/docs/docs_site.dart';

/// The docs.page site of Fiber, published from `main` at
/// `https://docs.page/d-fiber/fiber_flutter`.
///
/// It is the one ordered list of the site: to add a page, add its source
/// here, then run `dart run tool/ci/bin/generate_docs.dart`. The pages are
/// written for the users of Fiber, so the `doc/internals.md` files of the
/// maintainers stay out.
const DocsSite fiberDocs = DocsSite(
  name: 'Fiber',
  description: 'A Flutter framework in two dependencies: fiber_app for the screens and fiber_services for the data.',
  repository: 'd-fiber/fiber_flutter',
  tabs: <DocsTab>[
    DocsTab(
      id: 'home',
      title: 'Home',
      href: '/',
      groups: <DocsGroup>[
        DocsGroup(
          title: 'Fiber',
          pages: <DocsPage>[
            DocsPage(
              title: 'Introduction',
              route: '/',
              source: 'README.md',
              omittedSections: <String>['Getting started', 'Working on the repository'],
            ),
            DocsPage(
              title: 'Getting started',
              route: '/getting-started',
              source: 'README.md',
              section: 'Getting started',
            ),
            DocsPage(title: 'Architecture', route: '/architecture', source: 'doc/architecture.md'),
          ],
        ),
      ],
    ),
    DocsTab(
      id: 'app',
      title: 'App',
      href: '/app',
      groups: <DocsGroup>[
        DocsGroup(
          title: 'fiber_app',
          pages: <DocsPage>[
            DocsPage(title: 'Overview', route: '/app', source: 'fiber/app/README.md'),
            DocsPage(title: 'Provider DevTools', route: '/app/devtools', source: 'fiber/app/devtools/README.md'),
          ],
        ),
        DocsGroup(
          title: 'Guides',
          pages: <DocsPage>[
            DocsPage(title: 'provider', route: '/app/provider', source: 'fiber/app/doc/provider.md'),
            DocsPage(title: 'navigator', route: '/app/navigator', source: 'fiber/app/doc/navigator.md'),
            DocsPage(title: 'strings', route: '/app/strings', source: 'fiber/app/doc/strings.md'),
            DocsPage(title: 'assets', route: '/app/assets', source: 'fiber/app/doc/assets.md'),
            DocsPage(title: 'format', route: '/app/format', source: 'fiber/app/doc/format.md'),
            DocsPage(title: 'money', route: '/app/money', source: 'fiber/app/doc/money.md'),
            DocsPage(title: 'measure', route: '/app/measure', source: 'fiber/app/doc/measure.md'),
            DocsPage(title: 'widgets_app', route: '/app/widgets-app', source: 'fiber/app/doc/widgets_app.md'),
            DocsPage(title: 'kit_common', route: '/app/kit-common', source: 'fiber/app/doc/kit_common.md'),
            DocsPage(title: 'lints', route: '/app/lints', source: 'fiber/app/doc/lints.md'),
          ],
        ),
      ],
    ),
    DocsTab(
      id: 'services',
      title: 'Services',
      href: '/services',
      groups: <DocsGroup>[
        DocsGroup(
          title: 'fiber_services',
          pages: <DocsPage>[DocsPage(title: 'Overview', route: '/services', source: 'fiber/services/README.md')],
        ),
        DocsGroup(
          title: 'Guides',
          pages: <DocsPage>[
            DocsPage(
              title: 'service_core',
              route: '/services/service-core',
              source: 'fiber/services/doc/service_core.md',
            ),
          ],
        ),
      ],
    ),
    DocsTab(
      id: 'data',
      title: 'Data',
      href: '/data',
      groups: <DocsGroup>[
        DocsGroup(
          title: 'Storage',
          pages: <DocsPage>[
            DocsPage(title: 'database', route: '/data/database', source: 'packages/database/README.md'),
            DocsPage(
              title: 'Database DevTools',
              route: '/data/database-devtools',
              source: 'packages/database/devtools/README.md',
            ),
          ],
        ),
        DocsGroup(
          title: 'Core',
          pages: <DocsPage>[
            DocsPage(title: 'env', route: '/data/env', source: 'packages/core/env/README.md'),
            DocsPage(title: 'json', route: '/data/json', source: 'packages/core/json/README.md'),
            DocsPage(title: 'log', route: '/data/log', source: 'packages/core/log/README.md'),
            DocsPage(title: 'observable', route: '/data/observable', source: 'packages/core/observable/README.md'),
            DocsPage(title: 'parity', route: '/data/parity', source: 'packages/core/parity/README.md'),
          ],
        ),
      ],
    ),
    DocsTab(
      id: 'shared',
      title: 'Shared packages',
      href: '/shared',
      groups: <DocsGroup>[
        DocsGroup(
          title: 'analytika',
          pages: <DocsPage>[
            DocsPage(
              title: 'Foundation',
              route: '/shared/analytika/foundation',
              source: 'packages/shared/analytika/foundation/README.md',
            ),
            DocsPage(title: 'App', route: '/shared/analytika/app', source: 'packages/shared/analytika/app/README.md'),
            DocsPage(
              title: 'Services',
              route: '/shared/analytika/services',
              source: 'packages/shared/analytika/services/README.md',
            ),
          ],
        ),
        DocsGroup(
          title: 'network_media',
          pages: <DocsPage>[
            DocsPage(
              title: 'Foundation',
              route: '/shared/network-media/foundation',
              source: 'packages/shared/network_media/foundation/README.md',
            ),
            DocsPage(
              title: 'App',
              route: '/shared/network-media/app',
              source: 'packages/shared/network_media/app/README.md',
            ),
            DocsPage(
              title: 'Services',
              route: '/shared/network-media/services',
              source: 'packages/shared/network_media/services/README.md',
            ),
          ],
        ),
      ],
    ),
    DocsTab(
      id: 'tooling',
      title: 'Tooling',
      href: '/tooling',
      groups: <DocsGroup>[
        DocsGroup(
          title: 'Command line',
          pages: <DocsPage>[DocsPage(title: 'fiber', route: '/tooling/cli', source: 'fiber/cli/README.md')],
        ),
        DocsGroup(
          title: 'Lints',
          pages: <DocsPage>[
            DocsPage(title: 'fiber_app_lints', route: '/tooling/app-lints', source: 'fiber/app/lints/README.md'),
            DocsPage(
              title: 'fiber_services_lints',
              route: '/tooling/services-lints',
              source: 'fiber/services/lints/README.md',
            ),
            DocsPage(
              title: 'fiber_lint_foundation',
              route: '/tooling/lint-foundation',
              source: 'packages/lint/README.md',
            ),
          ],
        ),
      ],
    ),
  ],
);
