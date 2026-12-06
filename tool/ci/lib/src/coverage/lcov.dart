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

/// The line coverage of one source file, read from an lcov report.
final class FileCoverage {
  /// The source file, as the report names it.
  final String path;

  /// The number of lines that can run.
  final int found;

  /// The number of those lines the tests ran.
  final int hit;

  /// The coverage of [path]: [hit] of its [found] lines ran.
  const FileCoverage({
    required this.path,
    required this.found,
    required this.hit,
  });

  /// [path] from its `lib/` folder, the same whichever command wrote the
  /// report.
  String get displayPath {
    final index = path.lastIndexOf('/lib/');
    return index == -1 ? path : path.substring(index + 1);
  }

  /// The share of lines that ran, from 0 to 100, or 100 for a file without
  /// a line that can run.
  double get percent => found == 0 ? 100 : hit * 100 / found;
}

/// The line coverage of a package, read from the `lcov.info` file that
/// `flutter test --coverage` or `coverage:test_with_coverage` writes.
///
/// Generated files (`*.g.dart`) are left out: their coverage says nothing
/// about the tests of the package.
///
/// ```dart
/// final report = LcovReport.parse(File('coverage/lcov.info').readAsStringSync());
/// report.percent; // 87.5
/// ```
final class LcovReport {
  /// The files of the report, generated files left out.
  final List<FileCoverage> files;

  /// A report of [files].
  const LcovReport(this.files);

  /// The report written in [source], the text of an lcov file.
  factory LcovReport.parse(String source) {
    final files = <FileCoverage>[];
    String? path;
    var found = 0;
    var hit = 0;
    final lines = <int, bool>{};
    for (final line in source.split('\n')) {
      final text = line.trim();
      if (text.startsWith('SF:')) {
        path = text.substring(3);
        found = 0;
        hit = 0;
        lines.clear();
      } else if (text.startsWith('DA:')) {
        final parts = text.substring(3).split(',');
        if (parts.length >= 2) {
          final number = int.tryParse(parts[0]) ?? -1;
          final count = int.tryParse(parts[1]) ?? 0;
          lines[number] = (lines[number] ?? false) || count > 0;
        }
      } else if (text.startsWith('LF:')) {
        found = int.tryParse(text.substring(3)) ?? 0;
      } else if (text.startsWith('LH:')) {
        hit = int.tryParse(text.substring(3)) ?? 0;
      } else if (text == 'end_of_record' && path != null) {
        if (found == 0 && lines.isNotEmpty) {
          found = lines.length;
          hit = lines.values.where((ran) => ran).length;
        }
        if (!path.endsWith('.g.dart')) {
          files.add(FileCoverage(path: path, found: found, hit: hit));
        }
        path = null;
      }
    }
    return LcovReport(files);
  }

  /// The lines that can run, in every file.
  int get found => files.fold(0, (total, file) => total + file.found);

  /// The lines the tests ran, in every file.
  int get hit => files.fold(0, (total, file) => total + file.hit);

  /// The share of lines that ran, from 0 to 100.
  double get percent => found == 0 ? 100 : hit * 100 / found;

  /// The summary of the package [packageName] in Markdown: the total, then
  /// the [worst] files with the lowest coverage.
  String markdown({required String packageName, int worst = 10}) {
    final buffer = StringBuffer()
      ..writeln('## Coverage of `$packageName`')
      ..writeln()
      ..writeln(
        '${percent.toStringAsFixed(1)} % of the lines '
        '($hit of $found, ${files.length} files).',
      );
    final sorted = files.where((file) => file.found > 0).toList()
      ..sort((a, b) => a.percent.compareTo(b.percent));
    if (sorted.isEmpty) return buffer.toString();
    buffer
      ..writeln()
      ..writeln('| Least covered files | Lines | Coverage |')
      ..writeln('| --- | --- | --- |');
    for (final file in sorted.take(worst)) {
      buffer.writeln(
        '| `${file.displayPath}` | ${file.hit} / ${file.found} '
        '| ${file.percent.toStringAsFixed(1)} % |',
      );
    }
    return buffer.toString();
  }
}
