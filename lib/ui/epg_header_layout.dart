/// Programme-guide header sizing (plan 211).
///
/// A phone held sideways (Galaxy S25 report, 2026-12-14)
/// leaves only ~360dp of height, and the guide's stacked
/// chrome — app bar, band switch, day selector, channel
/// header — took over half of it, squeezing the grid.
/// When the window is landscape and short, every header
/// row shrinks; portrait phones and larger landscape
/// windows (tablets, desktop) keep the standard sizes.
library;

import 'dart:ui' show Size;

/// Heights of the guide's header rows for one window size.
class EpgHeaderLayout {
  const EpgHeaderLayout._({
    required this.compact,
    required this.appBarHeight,
    required this.bandVerticalPadding,
    required this.daySelectorHeight,
    required this.channelHeaderHeight,
    required this.channelLogoHeight,
  });

  /// The standard layout: portrait, and landscape windows
  /// tall enough that the chrome is not in the way.
  static const EpgHeaderLayout normal = EpgHeaderLayout._(
    compact: false,
    appBarHeight: null,
    bandVerticalPadding: 8,
    daySelectorHeight: 48,
    channelHeaderHeight: 54,
    channelLogoHeight: 24,
  );

  /// The short-landscape layout. Together the rows give
  /// back about 50dp to the grid on a phone held sideways.
  static const EpgHeaderLayout compactLayout = EpgHeaderLayout._(
    compact: true,
    appBarHeight: 40,
    bandVerticalPadding: 4,
    daySelectorHeight: 36,
    channelHeaderHeight: 44,
    channelLogoHeight: 16,
  );

  /// Landscape windows shorter than this use the compact
  /// header. Phone landscape heights sit around
  /// 360-430dp; small tablets in landscape are ~600dp.
  static const double compactMaxHeight = 500;

  factory EpgHeaderLayout.forSize(Size size) =>
      size.width > size.height && size.height < compactMaxHeight
      ? compactLayout
      : normal;

  final bool compact;

  /// AppBar toolbar height; null keeps the platform
  /// default in the normal layout.
  final double? appBarHeight;
  final double bandVerticalPadding;
  final double daySelectorHeight;
  final double channelHeaderHeight;
  final double channelLogoHeight;
}
