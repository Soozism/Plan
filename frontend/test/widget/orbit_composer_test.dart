import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/app/widgets/orbit_composer.dart';

void main() {
  group('parseOrbitAmount', () {
    test('fa digits with هزار multiplier', () {
      final r = parseOrbitAmount('۲۵۰هزار قهوه');
      expect(r, isNotNull);
      expect(r!.$1, 250000);
      expect(r.$2, 'قهوه');
    });
    test('تومان converts to Rial', () {
      final r = parseOrbitAmount('50000 تومان ناهار');
      expect(r!.$1, 500000);
      expect(r.$2, 'ناهار');
    });
    test('میلیون multiplier', () {
      expect(parseOrbitAmount('۵میلیون حقوق')!.$1, 5000000);
    });
    test('grouped digits', () {
      expect(parseOrbitAmount('1,250,000 اجاره')!.$1, 1250000);
    });
    test('no number returns null', () {
      expect(parseOrbitAmount('خرید کتاب'), isNull);
    });
  });

  group('OrbitContext.fromLocation', () {
    test('area room', () {
      expect(OrbitContext.fromLocation('/areas/abc').areaId, 'abc');
    });
    test('project workspace', () {
      expect(OrbitContext.fromLocation('/projects/p1').projectId, 'p1');
    });
    test('goal', () {
      expect(OrbitContext.fromLocation('/goals/g1').goalId, 'g1');
    });
    test('elsewhere is empty', () {
      expect(OrbitContext.fromLocation('/finance').isEmpty, isTrue);
      expect(OrbitContext.fromLocation('/overview').isEmpty, isTrue);
    });
  });
}
