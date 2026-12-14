import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:tmhb/ui/epg_header_layout.dart';

void main() {
  group('EpgHeaderLayout.forSize (plan 211)', () {
    test('phone landscape (Galaxy S25 class) is compact', () {
      final layout = EpgHeaderLayout.forSize(const Size(780, 360));
      expect(layout.compact, isTrue);
      expect(layout.appBarHeight, 40);
      expect(layout.daySelectorHeight, lessThan(48));
      expect(layout.channelHeaderHeight, lessThan(54));
    });

    test('phone portrait keeps the normal header', () {
      final layout = EpgHeaderLayout.forSize(const Size(360, 780));
      expect(layout.compact, isFalse);
      expect(layout.appBarHeight, isNull);
      expect(layout.channelHeaderHeight, 54);
    });

    test('tablet landscape keeps the normal header', () {
      final layout = EpgHeaderLayout.forSize(const Size(1180, 820));
      expect(layout.compact, isFalse);
    });

    test('short landscape boundary', () {
      expect(EpgHeaderLayout.forSize(const Size(900, 499)).compact, isTrue);
      expect(EpgHeaderLayout.forSize(const Size(900, 500)).compact, isFalse);
      expect(EpgHeaderLayout.forSize(const Size(500, 500)).compact, isFalse);
    });
  });
}
