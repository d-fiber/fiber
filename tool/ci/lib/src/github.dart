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

/// The files and conventions GitHub Actions gives a step.
///
/// Outside GitHub Actions, on a laptop, the outputs and the summary have no
/// file to go to: [setOutput] and [appendSummary] then do nothing, and the
/// scripts only print to the terminal.
final class GitHubActions {
  final Map<String, String> _environment;

  /// The GitHub Actions of the process [environment].
  GitHubActions([Map<String, String>? environment])
    : _environment = environment ?? Platform.environment;

  /// Whether the script runs in a GitHub Actions job.
  bool get isActive => _environment['GITHUB_ACTIONS'] == 'true';

  /// Sets the output [name] of the step to [value], read by the next jobs as
  /// `needs.<job>.outputs.<name>`.
  ///
  /// The value may span several lines.
  void setOutput({required String name, required String value}) {
    final path = _environment['GITHUB_OUTPUT'];
    if (path == null || path.isEmpty) return;
    final delimiter = 'CALEB_CI_${DateTime.now().microsecondsSinceEpoch}';
    File(path).writeAsStringSync(
      '$name<<$delimiter\n$value\n$delimiter\n',
      mode: FileMode.append,
    );
  }

  /// The url of the repository of the workflow, such as
  /// `https://github.com/owner/repository.git`, or null outside GitHub
  /// Actions.
  String? get repositoryUrl {
    final server = _environment['GITHUB_SERVER_URL'];
    final repository = _environment['GITHUB_REPOSITORY'];
    if (server == null || repository == null) return null;
    return '$server/$repository.git';
  }

  /// Adds [markdown] to the summary page of the job.
  void appendSummary(String markdown) {
    final path = _environment['GITHUB_STEP_SUMMARY'];
    if (path == null || path.isEmpty) return;
    File(path).writeAsStringSync('$markdown\n', mode: FileMode.append);
  }

  /// The line that makes GitHub show [message] as an error on [line] of
  /// [file], in the job log and in the files tab of a pull request.
  ///
  /// Outside GitHub Actions it is a plain `file:line: message` line.
  String errorLine({required String message, String? file, int? line}) {
    if (!isActive) {
      final location = file == null
          ? ''
          : '$file${line == null ? '' : ':$line'}: ';
      return '$location$message';
    }
    final properties = <String>[
      if (file != null) 'file=$file',
      if (line != null) 'line=$line',
    ].join(',');
    final escaped = message
        .replaceAll('%', '%25')
        .replaceAll('\r', '%0D')
        .replaceAll('\n', '%0A');
    return properties.isEmpty
        ? '::error::$escaped'
        : '::error $properties::$escaped';
  }
}
