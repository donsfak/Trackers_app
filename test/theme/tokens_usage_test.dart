import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Colours, type sizes and radii belong to lib/config/theme.
/// See docs/design-system.md.
void main() {
  final rules = {
    'colour': RegExp(r'\bColors\.|\bColor\(0x|Color\.from'),
    'font size': RegExp(r'fontSize:\s*\d'),
    'radius': RegExp(r'\.circular\(\s*\d'),
    'spacing': RegExp(r'EdgeInsets\.\w+\([^)]*\b(?!0\b)\d'),
  };

  for (final MapEntry(key: name, value: pattern) in rules.entries) {
    test('no literal $name in screens and widgets', () {
      final offenders = [
        for (final dir in ['lib/screens', 'lib/widgets', 'lib/utils'])
          for (final file in Directory(dir).listSync(recursive: true))
            if (file is File && file.path.endsWith('.dart'))
              for (final match in pattern.allMatches(file.readAsStringSync()))
                '${file.path}: ${match[0]}',
      ];
      expect(offenders, isEmpty);
    });
  }
}
