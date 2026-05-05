import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:razr_dice/display/display_mode.dart';

void main() {
  group('DisplayModeClassifier', () {
    DisplayMode classify(
      double width,
      double height, [
      Orientation orientation = Orientation.portrait,
    ]) {
      final m = DisplayMetrics(
        size: Size(width, height),
        orientation: orientation,
      );
      return DisplayModeClassifier.classify(m);
    }

    // Rule: shortestSide >= 400 → internal (primary/main); < 400 → cover (external).
    test('small shortestSide (~360) → cover', () {
      expect(classify(360, 800), DisplayMode.cover);
      expect(classify(360, 900), DisplayMode.cover);
      expect(classify(370, 800), DisplayMode.cover);
      expect(classify(368, 368), DisplayMode.cover);
      expect(classify(385, 390), DisplayMode.cover);
      expect(classify(399, 500), DisplayMode.cover);
    });

    test('large shortestSide (~409 or more) → internal', () {
      expect(classify(409, 413), DisplayMode.internal);
      expect(classify(413, 409), DisplayMode.internal);
      expect(classify(400, 420), DisplayMode.internal);
      expect(classify(450, 500), DisplayMode.internal);
    });

    test('landscape: shortestSide still decides', () {
      expect(classify(800, 360), DisplayMode.cover); // 360 < 400
      expect(classify(800, 360, Orientation.landscape), DisplayMode.cover);
      expect(classify(800, 400), DisplayMode.internal); // 400 >= 400
    });

    test('at breakpoint 400 → internal', () {
      expect(classify(400, 500), DisplayMode.internal);
      expect(classify(399, 500), DisplayMode.cover);
    });

    test('large displays (> 450 shortestSide) → internal', () {
      expect(classify(500, 800), DisplayMode.internal);
      expect(classify(600, 900), DisplayMode.internal);
    });
  });
}
