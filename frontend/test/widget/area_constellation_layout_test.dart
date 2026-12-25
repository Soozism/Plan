import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/features/overview/presentation/overview_page.dart';

void main() {
  group('AreaConstellationLayout bounds', () {
    for (final width in [1600.0, 1024.0, 700.0, 390.0, 320.0]) {
      for (final n in [0, 1, 2, 3, 4, 7, 12, 20]) {
        test('width=$width areas=$n all orbs inside, no overlap', () {
          final fractions = [
            for (var i = 0; i < n; i++) (i % 5) / 4,
          ];
          final layout = AreaConstellationLayout.compute(
            width: width,
            fractions: fractions,
          );
          expect(layout.orbs.length, n);
          for (final orb in layout.orbs) {
            expect(orb.left, greaterThanOrEqualTo(0), reason: '$orb');
            expect(orb.top, greaterThanOrEqualTo(0), reason: '$orb');
            expect(orb.right, lessThanOrEqualTo(width), reason: '$orb');
            expect(orb.bottom, lessThanOrEqualTo(layout.height),
                reason: '$orb vs h=${layout.height}');
            expect(orb.width, greaterThanOrEqualTo(44));
          }
          for (var i = 0; i < n; i++) {
            for (var j = i + 1; j < n; j++) {
              expect(layout.orbs[i].overlaps(layout.orbs[j]), isFalse,
                  reason: '${layout.orbs[i]} overlaps ${layout.orbs[j]}');
            }
          }
        });
      }
    }
  });
}
