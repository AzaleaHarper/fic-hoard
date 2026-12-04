import 'package:flutter/painting.dart';

/// How far apart [a] and [b] are to the eye, as the accessibility
/// guidelines measure it: 1 for the same colour, 21 for black on white.
/// Words want 4.5 against what is behind them; a ring, an edge or an
/// icon wants 3.
double contrast(Color a, Color b) {
  final (one, other) = (a.computeLuminance(), b.computeLuminance());
  final (high, low) = one > other ? (one, other) : (other, one);
  return (high + 0.05) / (low + 0.05);
}
