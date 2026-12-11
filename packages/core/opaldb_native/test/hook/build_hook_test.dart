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

@Timeout(Duration(minutes: 10))
library;

import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../hook/build.dart' as build_hook;
import '../../hook/src/cargo.dart';
import '../../hook/src/engine.dart';

void main() {
  final packageRoot = Directory.current.uri;
  final committed = [
    for (final target in EngineTarget.desktop)
      if (PrebuiltManifest.read(target.prebuiltDirectory(packageRoot)) != null)
        target,
  ];

  group('EngineTarget', () {
    test('names a target as the folders of native/prebuilt', () {
      expect(EngineTarget.desktop.map((target) => target.name), [
        'macos-arm64',
        'macos-x64',
        'linux-x64',
        'linux-arm64',
        'windows-x64',
        'windows-arm64',
      ]);
      for (final target in EngineTarget.desktop) {
        final parsed = EngineTarget.parse(target.name);
        expect(parsed.os, target.os);
        expect(parsed.architecture, target.architecture);
      }
    });

    test('refuses a name that is not a target', () {
      for (final name in ['macos', 'macos-', 'beos-x64', 'linux-sparc']) {
        expect(() => EngineTarget.parse(name), throwsFormatException);
      }
    });
  });

  group('the hook', () {
    for (final target in committed) {
      test('hands over the prebuilt library of $target', () async {
        await testCodeBuildHook(
          mainMethod: build_hook.main,
          targetOS: target.os,
          targetArchitecture: target.architecture,
          check: (input, output) {
            final directory = target.prebuiltDirectory(packageRoot);
            final asset = output.assets.code.single;
            expect(asset.id, 'package:opaldb/native');
            expect(asset.linkMode, isA<DynamicLoadingBundled>());
            expect(asset.file, directory.resolve(target.libraryFileName));
            expect(output.dependencies, [
              directory.resolve(PrebuiltManifest.fileName),
              directory.resolve(target.libraryFileName),
            ]);
          },
        );
      });
    }

    test('builds the library from its sources when asked to', () async {
      final target = EngineTarget(
        os: OS.current,
        architecture: Architecture.current,
      );
      await testCodeBuildHook(
        mainMethod: build_hook.main,
        userDefines: PackageUserDefines(
          workspacePubspec: PackageUserDefinesSource(
            defines: {'source_build': true},
            basePath: packageRoot,
          ),
        ),
        check: (input, output) {
          final asset = output.assets.code.single;
          expect(
            asset.file,
            input.outputDirectoryShared.resolve(
              'cargo/${target.rustTriple}/release/${target.libraryFileName}',
            ),
          );
          expect(File.fromUri(asset.file!).existsSync(), isTrue);
          expect(
            output.dependencies,
            contains(packageRoot.resolve('native/ffi/src/lib.rs')),
          );
        },
      );
    });
  });

  group('verifiedPrebuilt', () {
    late Directory root;
    late EngineTarget target;
    late File library;

    setUp(() {
      root = Directory.systemTemp.createTempSync('opaldb_prebuilt');
      target = EngineTarget.desktop.first;
      final directory = Directory.fromUri(target.prebuiltDirectory(root.uri))
        ..createSync(recursive: true);
      library = File(p.join(directory.path, target.libraryFileName))
        ..writeAsBytesSync([for (var index = 0; index < 4096; index++) index]);
      PrebuiltManifest(
        file: target.libraryFileName,
        sha256: fileDigest(library),
        bytes: library.lengthSync(),
        triple: target.rustTriple,
        sources: 'sources',
      ).write(directory.uri);
    });

    tearDown(() => root.deleteSync(recursive: true));

    test('hands over a library that matches its manifest', () {
      final verified = verifiedPrebuilt(packageRoot: root.uri, target: target);
      expect(verified?.path, library.path);
    });

    test('finds nothing for a target without a manifest', () {
      expect(
        verifiedPrebuilt(
          packageRoot: root.uri,
          target: EngineTarget.desktop[2],
        ),
        isNull,
      );
    });

    test('refuses a library whose bytes changed', () {
      final bytes = library.readAsBytesSync();
      bytes[100] ^= 0xff;
      library.writeAsBytesSync(bytes);
      expect(
        () => verifiedPrebuilt(packageRoot: root.uri, target: target),
        throwsA(
          isA<EngineBuildError>().having(
            (error) => error.message,
            'message',
            allOf(
              contains('does not match its manifest'),
              contains('refuses to load it'),
              contains(fileDigest(library)),
            ),
          ),
        ),
      );
    });

    test('refuses a library cut short', () {
      library.writeAsBytesSync(library.readAsBytesSync().sublist(0, 100));
      expect(
        () => verifiedPrebuilt(packageRoot: root.uri, target: target),
        throwsA(isA<EngineBuildError>()),
      );
    });

    test('says a library named by its manifest is missing', () {
      library.deleteSync();
      expect(
        () => verifiedPrebuilt(packageRoot: root.uri, target: target),
        throwsA(
          isA<EngineBuildError>().having(
            (error) => error.message,
            'message',
            contains('is missing'),
          ),
        ),
      );
    });

    test('says a manifest that cannot be read is broken', () {
      File.fromUri(
        target.prebuiltDirectory(root.uri).resolve(PrebuiltManifest.fileName),
      ).writeAsStringSync('{"file": 3}');
      expect(
        () => verifiedPrebuilt(packageRoot: root.uri, target: target),
        throwsA(
          isA<EngineBuildError>().having(
            (error) => error.message,
            'message',
            contains('cannot be read'),
          ),
        ),
      );
    });
  });

  test('says what to install when cargo is missing', () async {
    await expectLater(
      buildFromSource(
        workspace: packageRoot.resolve('native/'),
        targetDirectory: Directory.systemTemp.uri.resolve('opaldb_none/'),
        target: EngineTarget.desktop.first,
        reason: 'opaldb has no prebuilt engine for macos-arm64',
        environment: {'PATH': ''},
      ),
      throwsA(
        isA<EngineBuildError>().having(
          (error) => error.message,
          'message',
          allOf(
            startsWith('opaldb has no prebuilt engine for macos-arm64, but '),
            contains('cargo was not found'),
            contains('https://rustup.rs'),
            contains('C compiler'),
          ),
        ),
      ),
    );
  });
}
