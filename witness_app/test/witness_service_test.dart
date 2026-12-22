import 'package:flutter_test/flutter_test.dart';
import 'package:witness_app/services/witness_service.dart';

void main() {
  group('WitnessService.csvField', () {
    test('wraps every field in quotes and doubles embedded quotes', () {
      expect(WitnessService.csvField('plain'), '"plain"');
      expect(WitnessService.csvField('say "hi"'), '"say ""hi"""');
      expect(WitnessService.csvField('a,b'), '"a,b"');
    });

    test('neutralises spreadsheet formulas', () {
      for (final start in ['=', '+', '-', '@']) {
        final out = WitnessService.csvField('${start}HYPERLINK("http://x","y")');
        expect(out.startsWith('"\''), isTrue, reason: start);
      }
      expect(WitnessService.csvField('\t=1+1'), startsWith('"\''));
      expect(WitnessService.csvField('safe=value'), '"safe=value"');
    });

    test('line breaks cannot start a new row', () {
      final out = WitnessService.csvField('a\nb\r\nc\rd');
      expect(out.contains('\n'), isFalse);
      expect(out.contains('\r'), isFalse);
      expect(out, '"a b c d"');
    });

    test('null and numbers are handled', () {
      expect(WitnessService.csvField(null), '""');
      expect(WitnessService.csvField(1700000000.5), '"1700000000.5"');
    });
  });

  group('WitnessService.buildProcessCsv', () {
    test('one header row and one row per process, key and time included', () {
      final csv = WitnessService.buildProcessCsv({
        'evil::/tmp/x': {
          'name': '=cmd|calc',
          'exe': '/tmp/x',
          'cmdline': 'x\nINJECTED,ROW',
          'create_time': 12.5,
        },
      });
      final lines = csv.trimRight().split('\n');
      expect(lines, hasLength(2));
      expect(lines[0],
          '"Process Key","Name","Executable","Command Line","Create Time"');
      expect(lines[1], contains('"\'=cmd|calc"'));
      expect(lines[1], contains('"x INJECTED,ROW"'));
      expect(lines[1], endsWith('"12.5"'));
    });

    test('a key that looks like a formula is neutralised too', () {
      final csv = WitnessService.buildProcessCsv({
        '=1+1::/bin/x': {'name': 'x'},
      });
      expect(csv.split('\n')[1], startsWith('"\'=1+1::/bin/x"'));
    });
  });

  group('WitnessService.isValidProcessKey', () {
    test('accepts normal keys', () {
      expect(WitnessService.isValidProcessKey('sshd::/usr/sbin/sshd'), isTrue);
      expect(WitnessService.isValidProcessKey('user::bob'), isTrue);
    });

    test('rejects empty, oversized and control-character keys', () {
      expect(WitnessService.isValidProcessKey(''), isFalse);
      expect(WitnessService.isValidProcessKey('a' * 4097), isFalse);
      expect(WitnessService.isValidProcessKey('a\nb'), isFalse);
      expect(WitnessService.isValidProcessKey('a\u0000b'), isFalse);
      expect(WitnessService.isValidProcessKey('a\u007fb'), isFalse);
    });
  });

  group('WitnessService.scriptPath', () {
    test('only ever returns the installed path or null, never a relative path',
        () {
      final path = WitnessService().scriptPath;
      expect(path == null || path == WitnessService.installedScriptPath,
          isTrue);
    });
  });
}
