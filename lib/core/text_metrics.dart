import 'package:flutter/widgets.dart';

/// Height of [lines] lines of text in [style] at the user's current
/// system text scale. Used to size fixed-height layouts (grids, horizontal
/// strips) so they grow with accessibility text sizes instead of overflowing.
double textLinesHeight(BuildContext context, TextStyle? style, int lines) {
  final painter = TextPainter(
    text: TextSpan(text: List.filled(lines, 'Ag').join('\n'), style: style),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: lines,
  )..layout();
  final height = painter.height;
  painter.dispose();
  return height;
}
