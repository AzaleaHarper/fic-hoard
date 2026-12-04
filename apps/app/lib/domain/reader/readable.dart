import 'dart:math' as math;

/// Colours as `0xRRGGBB`, and what makes one readable on another.
///
/// A writer's own colours (a work skin's) were chosen for one paper, as a
/// rule a white one. On another (a dark one) they can all but vanish:
/// navy on black. What is drawn keeps the writer's colour as near as it
/// can and still be read, as a browser's reader mode does.

/// How far apart [one] and [other] are to the eye, as the accessibility
/// guidelines count it: 1 for the same colour, 21 for black on white.
/// Text wants 4.5.
double contrastOf(int one, int other) {
  final (a, b) = (_luminance(one), _luminance(other));
  return a > b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05);
}

/// [colour] as it is, where it can be read on [ground] ([atLeast] to 1);
/// otherwise the same hue made only as much lighter or darker as it takes
/// (whichever is the smaller change that reaches it, or comes nearest).
int readableOn(int colour, int ground, {double atLeast = 4.5}) {
  if (contrastOf(colour, ground) >= atLeast) return colour;
  final (hue, saturation, lightness) = _hsl(colour);
  int at(double l) => _rgb(hue, saturation, l);

  /// The nearest lightness from [lightness] toward [end] that reads, or
  /// null where even [end] does not.
  double? toward(double end) {
    if (contrastOf(at(end), ground) < atLeast) return null;
    var (near, far) = (lightness, end);
    for (var step = 0; step < 24; step++) {
      final middle = (near + far) / 2;
      if (contrastOf(at(middle), ground) >= atLeast) {
        far = middle;
      } else {
        near = middle;
      }
    }
    return far;
  }

  final lighter = toward(1);
  final darker = toward(0);
  return switch ((lighter, darker)) {
    (final up?, final down?) => at(
      (up - lightness).abs() <= (lightness - down).abs() ? up : down,
    ),
    (final up?, null) => at(up),
    (null, final down?) => at(down),
    // (Neither reaches it, on a ground halfway between black and white:
    // whichever end shows more.)
    (null, null) =>
      contrastOf(0xFFFFFF, ground) >= contrastOf(0x000000, ground)
          ? 0xFFFFFF
          : 0x000000,
  };
}

double _luminance(int colour) {
  double part(int shift) {
    final value = ((colour >> shift) & 0xFF) / 255;
    return value <= 0.04045
        ? value / 12.92
        : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * part(16) + 0.7152 * part(8) + 0.0722 * part(0);
}

(double, double, double) _hsl(int colour) {
  final r = ((colour >> 16) & 0xFF) / 255;
  final g = ((colour >> 8) & 0xFF) / 255;
  final b = (colour & 0xFF) / 255;
  final high = math.max(r, math.max(g, b));
  final low = math.min(r, math.min(g, b));
  final lightness = (high + low) / 2;
  if (high == low) return (0, 0, lightness);
  final range = high - low;
  final saturation = lightness > 0.5
      ? range / (2 - high - low)
      : range / (high + low);
  final hue = high == r
      ? ((g - b) / range + (g < b ? 6 : 0))
      : high == g
      ? ((b - r) / range + 2)
      : ((r - g) / range + 4);
  return (hue / 6, saturation, lightness);
}

int _rgb(double hue, double saturation, double lightness) {
  double channel(double p, double q, double t) {
    var at = t;
    if (at < 0) at += 1;
    if (at > 1) at -= 1;
    if (at < 1 / 6) return p + (q - p) * 6 * at;
    if (at < 1 / 2) return q;
    if (at < 2 / 3) return p + (q - p) * (2 / 3 - at) * 6;
    return p;
  }

  final double r;
  final double g;
  final double b;
  if (saturation == 0) {
    r = g = b = lightness;
  } else {
    final q = lightness < 0.5
        ? lightness * (1 + saturation)
        : lightness + saturation - lightness * saturation;
    final p = 2 * lightness - q;
    r = channel(p, q, hue + 1 / 3);
    g = channel(p, q, hue);
    b = channel(p, q, hue - 1 / 3);
  }
  int byte(double value) => (value * 255).round().clamp(0, 255);
  return byte(r) << 16 | byte(g) << 8 | byte(b);
}
