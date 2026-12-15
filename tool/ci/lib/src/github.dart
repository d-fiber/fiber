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
/// Outside GitHub Actions, on a laptop, the summary has no
/// file to go to: [appendSummary] then does nothing, and the
/// scripts only print to the terminal.
final class GitHubActions {
  final Map<String, String> _environment;

  /// The GitHub Actions of the process [environment].
  GitHubActions([Map<String, String>? environment]) : _environment = environment ?? Platform.environment;

  /// Whether the script runs in a GitHub Actions job.
  bool get isActive => _environment['GITHUB_ACTIONS'] == 'true';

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
      final location = file == null ? '' : '$file${line == null ? '' : ':$line'}: ';
      return '$location$message';
    }
    final properties = <String>[if (file != null) 'file=$file', if (line != null) 'line=$line'].join(',');
    final escaped = message.replaceAll('%', '%25').replaceAll('\r', '%0D').replaceAll('\n', '%0A');
    return properties.isEmpty ? '::error::$escaped' : '::error $properties::$escaped';
  }
}
