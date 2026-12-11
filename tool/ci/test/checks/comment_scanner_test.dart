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

import 'package:caleb_ci/src/checks/comments/comment_check.dart';
import 'package:caleb_ci/src/checks/comments/comment_scanner.dart';
import 'package:test/test.dart';

void main() {
  List<int> scan({required String path, required String source}) =>
      CommentCheck.scannerFor(path: path, isNative: true)!.commentLines(source);

  group('Kotlin', () {
    test('line and block comments are found', () {
      // Arrange
      const source = 'val a = 1 // one\n/* two\n three */\nval b = 2\n';

      // Act
      final lines = scan(path: 'A.kt', source: source);

      // Assert
      expect(lines, <int>[1, 2]);
    });

    test('a URL in a string or a raw string is not a comment', () {
      // Arrange
      const source =
          'val url = "https://pub.dev/packages"\n'
          'val raw = """\n  // not a comment\n"""\n'
          "val slash = '/'\n";

      // Act
      final lines = scan(path: 'A.kt', source: source);

      // Assert
      expect(lines, isEmpty);
    });

    test('nested block comments end at the outer close', () {
      // Arrange
      const source = '/* a /* b */ c */ val x = "//"\n';

      // Act
      final lines = scan(path: 'A.kts', source: source);

      // Assert
      expect(lines, <int>[1]);
    });
  });

  group('Swift', () {
    test('a doc comment is found and a raw string is skipped', () {
      // Arrange
      const source = '/// Doc.\nlet a = #"no // comment"#\nlet b = "x" // c\n';

      // Act
      final lines = scan(path: 'A.swift', source: source);

      // Assert
      expect(lines, <int>[1, 3]);
    });

    test('#if and #available are not comments', () {
      // Arrange
      const source = '#if os(iOS)\nif #available(iOS 17, *) {}\n#endif\n';

      // Act
      final lines = scan(path: 'A.swift', source: source);

      // Assert
      expect(lines, isEmpty);
    });
  });

  group('C and C++', () {
    test('#include and #if are not comments', () {
      // Arrange
      const source =
          '#include <flutter_linux/flutter_linux.h>\n#include "a//b.h"\n'
          '#if defined(_WIN32)\n#endif\n';

      // Act
      final lines = scan(path: 'a.cc', source: source);

      // Assert
      expect(lines, isEmpty);
    });

    test('a comment after #endif is found', () {
      // Arrange
      const source = '#ifndef A_H_\n#define A_H_\n#endif  // A_H_\n';

      // Act
      final lines = scan(path: 'a.h', source: source);

      // Assert
      expect(lines, <int>[3]);
    });

    test('a raw string, a character and a digit separator are skipped', () {
      // Arrange
      const source = 'auto a = R"(// not)";\nchar q = \'"\';\nint n = 1\'000; // yes\n';

      // Act
      final lines = scan(path: 'a.cpp', source: source);

      // Assert
      expect(lines, <int>[3]);
    });
  });

  group('CMake, podspec and properties', () {
    test('a # in a CMake string is not a comment', () {
      // Arrange
      const source = 'set(A "#not")\n# yes\nmessage("x") # yes too\n#[[ block\n]]\n';

      // Act
      final lines = scan(path: 'CMakeLists.txt', source: source);

      // Assert
      expect(lines, <int>[2, 3, 4]);
    });

    test('a # in a podspec string is not a comment', () {
      // Arrange
      const source = "s.name = 'daemon#1'\ns.version = '1.0' # yes\n";

      // Act
      final lines = scan(path: 'daemon.podspec', source: source);

      // Assert
      expect(lines, <int>[2]);
    });

    test('a properties comment starts its line', () {
      // Arrange
      const source = 'a=b#c\n# yes\n! yes\n';

      // Act
      final lines = scan(path: 'gradle.properties', source: source);

      // Assert
      expect(lines, <int>[2, 3]);
    });

    test('a .gitignore comment starts its line and a ! line is a pattern', () {
      // Arrange
      const source = 'build/\n# yes\n!keep/\na#b\n';

      // Act
      final lines = scan(path: 'example/app/.gitignore', source: source);

      // Assert
      expect(lines, <int>[2]);
    });
  });

  group('xcconfig and Windows resources', () {
    test('an xcconfig comment is found and #include is not one', () {
      // Arrange
      const source = '#include "Generated.xcconfig"\n// yes\nA = "https://pub.dev"\n';

      // Act
      final lines = scan(path: 'Flutter/Debug.xcconfig', source: source);

      // Assert
      expect(lines, <int>[2]);
    });

    test('a comment of a resource script is found', () {
      // Arrange
      const source = '#include "resource.h"\n// yes\nVALUE "CompanyName", "a//b"\n';

      // Act
      final lines = scan(path: 'runner/Runner.rc', source: source);

      // Assert
      expect(lines, <int>[2]);
    });
  });

  group('XML', () {
    test('an XML comment is found outside CDATA', () {
      // Arrange
      const source = '<a>\n<!-- yes -->\n<![CDATA[<!-- no -->]]>\n</a>\n';

      // Act
      final lines = scan(path: 'AndroidManifest.xml', source: source);

      // Assert
      expect(lines, <int>[2]);
    });

    test('HTML, entitlements, manifests and Xcode schemes are XML', () {
      // Arrange
      const paths = <String>[
        'web/index.html',
        'Runner/Release.entitlements',
        'runner/runner.exe.manifest',
        'xcschemes/Runner.xcscheme',
        'xcshareddata/WorkspaceSettings.xcsettings',
        'Runner.xcworkspace/contents.xcworkspacedata',
      ];
      const source = '<a>\n<!-- yes -->\n</a>\n';

      // Act
      final lines = paths.map((path) => scan(path: path, source: source));

      // Assert
      expect(lines, everyElement(<int>[2]));
    });
  });

  group('YAML', () {
    const scanner = YamlCommentScanner();

    test('a full line and a trailing comment are found', () {
      // Arrange
      const source = '# top\nname: provider # trailing\n';

      // Act
      final lines = scanner.commentLines(source);

      // Assert
      expect(lines, <int>[1, 2]);
    });

    test('a # in a quoted value, a URL or a plain word is not a comment', () {
      // Arrange
      const source =
          'a: "x # y"\nb: \'it\'\'s # here\'\nc: https://x.dev/#top\n'
          "d: C#\ne: it's fine\n";

      // Act
      final lines = scanner.commentLines(source);

      // Assert
      expect(lines, isEmpty);
    });

    test('the text of a block scalar is not YAML', () {
      // Arrange
      const source =
          'steps:\n  - run: |\n      # a shell comment\n      echo "#"\n'
          '  - name: next # yes\n';

      // Act
      final lines = scanner.commentLines(source);

      // Assert
      expect(lines, <int>[5]);
    });

    test('a block scalar item of a list ends at its indentation', () {
      // Arrange
      const source = 'list:\n  - >-\n    # text\n  # comment\n';

      // Act
      final lines = scanner.commentLines(source);

      // Assert
      expect(lines, <int>[4]);
    });
  });

  group('JSON', () {
    test('a // in a string is not a comment', () {
      // Arrange
      const source = '{\n  "url": "https://pub.dev",\n  // yes\n  "a": 1\n}\n';

      // Act
      final lines = scan(path: 'a.json', source: source);

      // Assert
      expect(lines, <int>[3]);
    });
  });

  test('a Dart file and a native file outside a plugin are not scanned', () {
    // Arrange
    const dart = 'lib/a.dart';
    const kotlin = 'android/A.kt';

    // Act
    final dartScanner = CommentCheck.scannerFor(path: dart, isNative: true);
    final kotlinScanner = CommentCheck.scannerFor(path: kotlin, isNative: false);

    // Assert
    expect(dartScanner, isNull);
    expect(kotlinScanner, isNull);
  });

  test('a file written by the Flutter tool is recognized', () {
    // Arrange
    const source = '//\n//  Generated file. Do not edit.\n//\n';

    // Act
    final isGenerated = CommentCheck.isGeneratedNative(source);

    // Assert
    expect(isGenerated, isTrue);
  });
}
