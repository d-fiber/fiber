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

import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

/// What a program run by [runLight] printed, and how it ended.
final class LightResult {
  /// The code the program exited with.
  final int exitCode;

  /// What the program printed on its standard output.
  final String stdout;

  /// What the program printed on its standard error.
  final String stderr;

  /// The result of a program that exited with [exitCode].
  const LightResult({required this.exitCode, required this.stdout, required this.stderr});
}

/// Runs [executable] with [arguments] in [folder], as `Process.runSync`
/// does, without copying the memory of the test process.
///
/// `Process.runSync` forks the whole virtual machine before it starts the
/// program, and on Linux a fork copies the page tables of every byte the
/// process holds: a test runner that holds gigabytes, as the whole suite
/// does, pays tens of milliseconds for each program it starts, on a virtual
/// machine of the CI more. The tests that run git hundreds of times per case
/// spent most of their time there. On Linux, this starts the program by
/// `posix_spawn`, whose `vfork` shares the memory of the process instead,
/// through a shell that hands back the exit code on a pipe, so that the
/// thread of `dart:io` that collects its children may take it first without
/// losing the code. Elsewhere, or when the folder does not exist, it calls
/// `Process.runSync`, which throws as it always did. A program the shell
/// does not find exits with 127, where `Process.runSync` throws.
///
/// ```dart
/// final head = runLight(executable: 'git', arguments: ['rev-parse', 'HEAD'], folder: clone);
/// ```
LightResult runLight({required String executable, required List<String> arguments, required String folder}) {
  final spawner = _Spawner.instance;
  if (spawner == null || !Directory(folder).existsSync()) {
    final result = Process.runSync(executable, arguments, workingDirectory: folder);
    return LightResult(exitCode: result.exitCode, stdout: '${result.stdout}', stderr: '${result.stderr}');
  }
  return spawner.run(executable: executable, arguments: arguments, folder: folder);
}

/// The functions of the C library [runLight] calls on Linux.
final class _Spawner {
  /// The spawner of this isolate, or `null` off Linux and where the C
  /// library lacks one of its functions.
  static final _Spawner? instance = _find();

  /// `O_WRONLY | O_CREAT | O_TRUNC` on Linux.
  static const _writeNew = 0x241;

  /// `O_CLOEXEC` on Linux.
  static const _closeOnExec = 0x80000;

  /// `EINTR`.
  static const _interrupted = 4;

  /// The bytes held for a `posix_spawn_file_actions_t`, more than any C
  /// library of Linux needs.
  static const _actionsSize = 256;

  /// What the shell runs: the program in the folder, without the pipe, then
  /// its exit code on the pipe, whose end it holds as the descriptor 3.
  static const _script = r'cd -- "$0" && "$@" 3>&-; echo $? >&3';

  /// `posix_spawnp`, then the other functions of the C library by their
  /// names, and `environ`, the environment of the process.
  final int Function(
    Pointer<Int32> pid,
    Pointer<Utf8> file,
    Pointer<Void> actions,
    Pointer<Void> attributes,
    Pointer<Pointer<Utf8>> arguments,
    Pointer<Pointer<Utf8>> environment,
  )
  _spawn;
  final int Function(Pointer<Void> actions) _initActions;
  final int Function(Pointer<Void> actions) _destroyActions;
  final int Function(Pointer<Void> actions, int descriptor, Pointer<Utf8> path, int flags, int mode) _addOpen;
  final int Function(Pointer<Void> actions, int descriptor, int target) _addDup2;
  final int Function(Pointer<Void> actions, int descriptor) _addClose;
  final int Function(Pointer<Int32> descriptors, int flags) _pipe;
  final int Function(int descriptor, Pointer<Uint8> buffer, int count) _read;
  final int Function(int descriptor) _close;
  final int Function(int pid, Pointer<Int32> status, int options) _waitPid;
  final Pointer<Int32> Function() _errno;
  final Pointer<Pointer<Pointer<Utf8>>> _environment;

  _Spawner({
    required this._spawn,
    required this._initActions,
    required this._destroyActions,
    required this._addOpen,
    required this._addDup2,
    required this._addClose,
    required this._pipe,
    required this._read,
    required this._close,
    required this._waitPid,
    required this._errno,
    required this._environment,
  });

  static _Spawner? _find() {
    if (!Platform.isLinux) return null;
    try {
      final library = DynamicLibrary.process();
      return _Spawner(
        spawn: library
            .lookupFunction<
              Int32 Function(
                Pointer<Int32>,
                Pointer<Utf8>,
                Pointer<Void>,
                Pointer<Void>,
                Pointer<Pointer<Utf8>>,
                Pointer<Pointer<Utf8>>,
              ),
              int Function(
                Pointer<Int32>,
                Pointer<Utf8>,
                Pointer<Void>,
                Pointer<Void>,
                Pointer<Pointer<Utf8>>,
                Pointer<Pointer<Utf8>>,
              )
            >('posix_spawnp'),
        initActions: library.lookupFunction<Int32 Function(Pointer<Void>), int Function(Pointer<Void>)>(
          'posix_spawn_file_actions_init',
        ),
        destroyActions: library.lookupFunction<Int32 Function(Pointer<Void>), int Function(Pointer<Void>)>(
          'posix_spawn_file_actions_destroy',
        ),
        addOpen: library
            .lookupFunction<
              Int32 Function(Pointer<Void>, Int32, Pointer<Utf8>, Int32, Uint32),
              int Function(Pointer<Void>, int, Pointer<Utf8>, int, int)
            >('posix_spawn_file_actions_addopen'),
        addDup2: library
            .lookupFunction<Int32 Function(Pointer<Void>, Int32, Int32), int Function(Pointer<Void>, int, int)>(
              'posix_spawn_file_actions_adddup2',
            ),
        addClose: library.lookupFunction<Int32 Function(Pointer<Void>, Int32), int Function(Pointer<Void>, int)>(
          'posix_spawn_file_actions_addclose',
        ),
        pipe: library.lookupFunction<Int32 Function(Pointer<Int32>, Int32), int Function(Pointer<Int32>, int)>(
          'pipe2',
        ),
        read: library
            .lookupFunction<IntPtr Function(Int32, Pointer<Uint8>, IntPtr), int Function(int, Pointer<Uint8>, int)>(
              'read',
            ),
        close: library.lookupFunction<Int32 Function(Int32), int Function(int)>('close'),
        waitPid: library
            .lookupFunction<Int32 Function(Int32, Pointer<Int32>, Int32), int Function(int, Pointer<Int32>, int)>(
              'waitpid',
            ),
        errno: library.lookupFunction<Pointer<Int32> Function(), Pointer<Int32> Function()>('__errno_location'),
        environment: library.lookup<Pointer<Pointer<Utf8>>>('environ'),
      );
    } on Object {
      return null;
    }
  }

  /// Runs [executable] with [arguments] in [folder], which exists.
  LightResult run({required String executable, required List<String> arguments, required String folder}) {
    final outputs = Directory.systemTemp.createTempSync('opaldb_spawn');
    final standardOutput = File('${outputs.path}/stdout');
    final standardError = File('${outputs.path}/stderr');
    try {
      final exitCode = _exitCodeOf(
        words: ['sh', '-c', _script, folder, executable, ...arguments],
        standardOutput: standardOutput.path,
        standardError: standardError.path,
      );
      return LightResult(
        exitCode: exitCode,
        stdout: systemEncoding.decode(standardOutput.readAsBytesSync()),
        stderr: systemEncoding.decode(standardError.readAsBytesSync()),
      );
    } finally {
      outputs.deleteSync(recursive: true);
    }
  }

  /// Starts the shell with [words], its outputs written to [standardOutput]
  /// and [standardError], and gives the exit code of the program it ran.
  int _exitCodeOf({required List<String> words, required String standardOutput, required String standardError}) =>
      using((arena) {
        final actions = arena<Uint8>(_actionsSize).cast<Void>();
        final descriptors = arena<Int32>(2);
        final pid = arena<Int32>();
        final arguments = arena<Pointer<Utf8>>(words.length + 1);
        for (var index = 0; index < words.length; index++) {
          arguments[index] = words[index].toNativeUtf8(allocator: arena);
        }
        arguments[words.length] = nullptr;
        _check(call: 'pipe2', result: _pipe(descriptors, _closeOnExec));
        final readEnd = descriptors[0];
        var writeEnd = descriptors[1];
        try {
          _check(call: 'posix_spawn_file_actions_init', result: _initActions(actions));
          try {
            _check(
              call: 'posix_spawn_file_actions_addopen',
              result: _addOpen(actions, 0, '/dev/null'.toNativeUtf8(allocator: arena), 0, 0),
            );
            _check(
              call: 'posix_spawn_file_actions_addopen',
              result: _addOpen(actions, 1, standardOutput.toNativeUtf8(allocator: arena), _writeNew, 384),
            );
            _check(
              call: 'posix_spawn_file_actions_addopen',
              result: _addOpen(actions, 2, standardError.toNativeUtf8(allocator: arena), _writeNew, 384),
            );
            _check(call: 'posix_spawn_file_actions_adddup2', result: _addDup2(actions, writeEnd, 3));
            _check(call: 'posix_spawn_file_actions_addclose', result: _addClose(actions, readEnd));
            _check(
              call: 'posix_spawnp',
              result: _spawn(pid, arguments[0], actions, nullptr, arguments, _environment.value),
            );
          } finally {
            _destroyActions(actions);
          }
          _close(writeEnd);
          writeEnd = -1;
          final code = _received(descriptor: readEnd, arena: arena);
          _waitPid(pid.value, arena<Int32>(), 0);
          final parsed = int.tryParse(code.trim());
          if (parsed == null) throw ProcessException(words[4], words.sublist(5), 'no exit code from sh: "$code"');
          return parsed;
        } finally {
          _close(readEnd);
          if (writeEnd >= 0) _close(writeEnd);
        }
      });

  /// What came on [descriptor] up to its end.
  String _received({required int descriptor, required Arena arena}) {
    final buffer = arena<Uint8>(64);
    final bytes = <int>[];
    while (true) {
      final count = _read(descriptor, buffer, 64);
      if (count == 0) return String.fromCharCodes(bytes);
      if (count < 0) {
        if (_errno().value == _interrupted) continue;
        throw ProcessException('sh', const [], 'read failed', _errno().value);
      }
      bytes.addAll(buffer.asTypedList(count));
    }
  }

  /// Throws when [call] gave [result], not 0: `posix_spawn` and its file
  /// actions give the error itself, the others -1 and set `errno`.
  void _check({required String call, required int result}) {
    if (result == 0) return;
    throw ProcessException('sh', const [], '$call failed', result == -1 ? _errno().value : result);
  }
}
