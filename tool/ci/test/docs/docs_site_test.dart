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
import 'package:test/test.dart';

void main() {
  group('DocsSite.parse', () {
    test('reads the routes of the sidebar, the tabs and the redirects', () {
      // Arrange
      const json = '''
{
  "name": "Sample",
  "tabs": [{"id": "home", "title": "Home", "href": "/"}, {"id": "tools", "title": "Tools", "href": "/tools"}],
  "sidebar": [
    {"group": "Sample", "tab": "home", "pages": [{"title": "Introduction", "href": "/"}]},
    {"group": "Tools", "tab": "tools", "pages": [{"title": "cli", "href": "/tools/cli"}]}
  ],
  "redirects": {"/tools": "/tools/cli"}
}
''';

      // Act
      final site = DocsSite.parse(json);

      // Assert
      expect(site.routes, <String>['/', '/tools/cli']);
      expect(site.tabs, <String>['/', '/tools']);
      expect(site.redirects, <String, String>{'/tools': '/tools/cli'});
    });

    test('refuses a page of the sidebar without href', () {
      // Arrange
      const json = '{"sidebar": [{"group": "Sample", "pages": [{"title": "Introduction"}]}]}';

      // Act
      DocsSite parse() => DocsSite.parse(json);

      // Assert
      expect(parse, throwsFormatException);
    });

    test('refuses a text that is not a JSON object', () {
      // Arrange
      const json = '[]';

      // Act
      DocsSite parse() => DocsSite.parse(json);

      // Assert
      expect(parse, throwsFormatException);
    });
  });

  group('the files of a route', () {
    test('the home page is the index of docs/', () {
      // Arrange
      const route = '/';

      // Act
      final files = DocsSite.filesOf(route);

      // Assert
      expect(files, <String>['docs/index.mdx']);
    });

    test('another route is its own file or the index of its folder', () {
      // Arrange
      const route = '/app';

      // Act
      final files = DocsSite.filesOf(route);

      // Assert
      expect(files, <String>['docs/app.mdx', 'docs/app/index.mdx']);
    });

    test('a file gives back its route', () {
      // Arrange
      const files = <String>['docs/index.mdx', 'docs/app/index.mdx', 'docs/app/provider.mdx', 'docs/logo.png'];

      // Act
      final routes = files.map(DocsSite.routeOf).toList();

      // Assert
      expect(routes, <String?>['/', '/app', '/app/provider', null]);
    });
  });

  test('a route opens when it is a page or a redirect', () {
    // Arrange
    const site = DocsSite(routes: <String>['/tools/cli'], redirects: <String, String>{'/tools': '/tools/cli'});

    // Act
    final opened = <bool>[site.opens('/tools/cli'), site.opens('/tools'), site.opens('/app')];

    // Assert
    expect(opened, <bool>[true, true, false]);
  });
}
