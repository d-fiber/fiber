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

/// A small site in three tabs: the root README split into an introduction
/// and a getting started page, an app package with one guide, and a command.
///
/// Its sources are [sampleSiteFiles].
const DocsSite sampleSite = DocsSite(
  name: 'Sample',
  description: 'A sample site.',
  repository: 'acme/sample',
  tabs: <DocsTab>[
    DocsTab(
      id: 'home',
      title: 'Home',
      href: '/',
      groups: <DocsGroup>[
        DocsGroup(
          title: 'Start',
          pages: <DocsPage>[
            DocsPage(
              title: 'Introduction',
              route: '/',
              source: 'README.md',
              omittedSections: <String>['Getting started'],
            ),
            DocsPage(
              title: 'Getting started',
              route: '/getting-started',
              source: 'README.md',
              section: 'Getting started',
            ),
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
          title: 'Guides',
          pages: <DocsPage>[
            DocsPage(title: 'Overview', route: '/app', source: 'app/README.md'),
            DocsPage(title: 'provider', route: '/app/provider', source: 'app/doc/provider.md'),
          ],
        ),
      ],
    ),
    DocsTab(
      id: 'tools',
      title: 'Tools',
      href: '/tools',
      groups: <DocsGroup>[
        DocsGroup(
          title: 'Command line',
          pages: <DocsPage>[DocsPage(title: 'fiber', route: '/tools/cli', source: 'cli/README.md')],
        ),
      ],
    ),
  ],
);

/// The sources of [sampleSite], with links to pages, to an anchor of a page,
/// to a file and a folder that are not pages, and to a maintainers' guide.
const Map<String, String> sampleSiteFiles = <String, String>{
  'README.md':
      '# Sample\n'
      '\n'
      'A sample framework, see [the app](app/README.md).\n'
      '\n'
      '## Getting started\n'
      '\n'
      'Install [the command](cli/README.md#install), then read [the example](example/lib).\n',
  'app/README.md':
      '# app\n'
      '\n'
      'The app side. Read the [provider guide](doc/provider.md#testing) and the [internals](doc/internals.md).\n',
  'app/doc/provider.md':
      '# provider\n'
      '\n'
      'State for screens, in a `Provider<T>`. Back to [the app](../README.md).\n',
  'app/doc/internals.md': '# internals\n\nFor the maintainers.\n',
  'cli/README.md':
      '# cli\n'
      '\n'
      'The command. See [main](../example/lib/main.dart) and <https://example.com>.\n'
      '\n'
      '## Install\n'
      '\n'
      'Run it.\n',
  'example/lib/main.dart': 'void main() {}\n',
};
