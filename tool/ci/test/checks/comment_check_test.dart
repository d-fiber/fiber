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

import 'dart:io';

import 'package:caleb_ci/src/checks/comments/comment_check.dart';
import 'package:caleb_ci/src/workspace/workspace.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../support/fixture_repository.dart';

void main() {
  List<String> findingPaths(FixtureRepository fixture) {
    final repository = fixture.repository;
    final check = CommentCheck(Workspace.load(repository: repository));
    return check.run(repository).map((finding) => finding.path).toSet().toList()..sort();
  }

  final app = <String, String>{
    'example/app/pubspec.yaml': pubspec(name: 'tasks'),
    'example/app/lib/main.dart': '// A Dart comment is allowed.\nvoid main() {}\n',
  };

  group('example apps', () {
    test('a folder of an example with a platform folder is an example app', () {
      // Arrange
      const files = <String>[
        'example/app/pubspec.yaml',
        'example/app/android/build.gradle.kts',
        'targets/app/example/pubspec.yaml',
        'targets/app/example/navigator/pubspec.yaml',
        'targets/app/example/navigator/ios/Runner/AppDelegate.swift',
        'targets/app/devtools/pubspec.yaml',
        'targets/app/devtools/web/index.html',
      ];

      // Act
      final apps = CommentCheck.exampleApps(files);

      // Assert
      expect(apps, <String>['example/app', 'targets/app/example/navigator']);
    });

    test('a comment in each platform folder and in the .gitignore is found', () {
      // Arrange
      final fixture = FixtureRepository.create(<String, String>{
        ...app,
        'example/app/.gitignore': '# Build outputs\nbuild/\n',
        'example/app/android/app/build.gradle.kts': 'android {\n    // TODO\n}\n',
        'example/app/android/gradle.properties': '# Gradle\norg.gradle.jvmargs=-Xmx4G\n',
        'example/app/ios/Flutter/Debug.xcconfig': '// Debug\n#include "Generated.xcconfig"\n',
        'example/app/ios/Runner/Runner.entitlements': '<plist>\n<!-- sandbox -->\n</plist>\n',
        'example/app/macos/Runner/AppDelegate.swift': '// App\nimport Cocoa\n',
        'example/app/linux/CMakeLists.txt': '# Project\nproject(tasks)\n',
        'example/app/windows/runner/Runner.rc': '// Icon\n#include "resource.h"\n',
        'example/app/windows/runner/runner.exe.manifest': '<assembly>\n<!-- Windows 10 -->\n</assembly>\n',
        'example/app/web/index.html': '<html>\n<!-- Favicon -->\n</html>\n',
      });

      // Act
      final paths = findingPaths(fixture);

      // Assert
      expect(paths, <String>[
        'example/app/.gitignore',
        'example/app/android/app/build.gradle.kts',
        'example/app/android/gradle.properties',
        'example/app/ios/Flutter/Debug.xcconfig',
        'example/app/ios/Runner/Runner.entitlements',
        'example/app/linux/CMakeLists.txt',
        'example/app/macos/Runner/AppDelegate.swift',
        'example/app/web/index.html',
        'example/app/windows/runner/Runner.rc',
        'example/app/windows/runner/runner.exe.manifest',
      ]);
    });

    test('native files without comments pass', () {
      // Arrange
      final fixture = FixtureRepository.create(<String, String>{
        ...app,
        'example/app/.gitignore': 'build/\n!keep/\n',
        'example/app/ios/Flutter/Debug.xcconfig': '#include "Generated.xcconfig"\n',
        'example/app/web/index.html': '<html>\n<base href="\$FLUTTER_BASE_HREF">\n</html>\n',
      });

      // Act
      final paths = findingPaths(fixture);

      // Assert
      expect(paths, isEmpty);
    });

    test('a native file outside the platform folders of an example app is not scanned', () {
      // Arrange
      final fixture = FixtureRepository.create(<String, String>{
        ...app,
        'example/app/tool/build.gradle.kts': '// Not a platform folder.\n',
        'packages/tool/pubspec.yaml': pubspec(name: 'tool'),
        'packages/tool/web/index.html': '<!-- Not an example. -->\n',
        '.gitignore': '# The root of the repository.\n',
      });

      // Act
      final paths = findingPaths(fixture);

      // Assert
      expect(paths, isEmpty);
    });
  });

  group('files a tool owns', () {
    test('the files that Xcode and the Flutter tool write are not checked', () {
      // Arrange
      final fixture = FixtureRepository.create(<String, String>{
        ...app,
        'example/app/ios/Runner.xcodeproj/project.pbxproj': '/* Begin PBXBuildFile section */\n',
        'example/app/ios/Flutter/Generated.xcconfig': '// Generated\n',
        'example/app/ios/Runner/GeneratedPluginRegistrant.m': '// Registrant\n',
        'example/app/linux/flutter/generated_plugins.cmake': '# Plugins\n',
        'example/app/linux/flutter/ephemeral/a.h': '// Ephemeral\n',
        'example/app/ios/Pods/Target.xcconfig': '// Pods\n',
        'example/app/ios/.symlinks/plugins/a/A.swift': '// Symlink\n',
        'example/app/android/build/a.xml': '<!-- Build -->\n',
      });

      // Act
      final paths = findingPaths(fixture);

      // Assert
      expect(paths, isEmpty);
    });

    test('each folder, name and extension of the lists is recognized', () {
      // Arrange
      const owned = <String>[
        'example/app/macos/Flutter/ephemeral/Flutter-Generated.xcconfig',
        'example/app/ios/Pods/Pods.xcodeproj/project.pbxproj',
        'example/app/ios/xcuserdata/a.xcscheme',
        'example/app/android/.gradle/a.properties',
        'example/app/android/app/.cxx/a.cmake',
        'example/app/windows/flutter/generated_plugin_registrant.cc',
        'example/app/ios/Flutter/flutter_export_environment.sh',
      ];
      const checked = <String>[
        'example/app/ios/Runner.xcodeproj/xcshareddata/xcschemes/Runner.xcscheme',
        'example/app/ios/Runner.xcworkspace/contents.xcworkspacedata',
        'example/app/ios/Flutter/Debug.xcconfig',
        'example/app/ios/Runner/Base.lproj/Main.storyboard',
      ];

      // Act
      final ownedResults = owned.map(CommentCheck.isToolOwned);
      final checkedResults = checked.map(CommentCheck.isToolOwned);

      // Assert
      expect(ownedResults, everyElement(isTrue));
      expect(checkedResults, everyElement(isFalse));
    });

    test('a symbolic link is not followed', () {
      // Arrange
      final fixture = FixtureRepository.create(<String, String>{
        ...app,
        'outside/A.swift': '// Outside the example app.\n',
      });
      final link = p.join(fixture.repository.root, 'example/app/ios/Runner/A.swift');
      Directory(p.dirname(link)).createSync(recursive: true);
      Link(link).createSync(p.join(fixture.repository.root, 'outside/A.swift'));

      // Act
      final paths = findingPaths(fixture);

      // Assert
      expect(paths, isEmpty);
    });
  });
}
