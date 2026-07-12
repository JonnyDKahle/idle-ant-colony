import 'package:flutter_test/flutter_test.dart';
import 'package:idle_ant_colony/core/utils/format.dart';

void main() {
  group('Format.duration', () {
    test('seconds', () => expect(Format.duration(45), '45s'));
    test('minutes + seconds',
        () => expect(Format.duration(754), '12m 34s'));
    test('hours + minutes', () => expect(Format.duration(5400), '1h 30m'));
    test('zero', () => expect(Format.duration(0), '0s'));
    test('negative clamps to zero', () => expect(Format.duration(-10), '0s'));
  });

  test('percent rounds', () {
    expect(Format.percent(63.4), '63%');
    expect(Format.percent(63.6), '64%');
  });
}
