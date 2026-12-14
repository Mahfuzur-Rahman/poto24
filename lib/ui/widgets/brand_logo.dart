import 'package:flutter/material.dart';

/// The full "potomac24" wordmark, in the right colours for light/dark mode.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.height = 30});

  final double height;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Image.asset(
      dark ? 'assets/images/logo_dark_mode.png' : 'assets/images/logo.png',
      height: height,
      filterQuality: FilterQuality.medium,
      cacheHeight: (height * MediaQuery.devicePixelRatioOf(context)).round(),
      semanticLabel: 'Potomac24',
    );
  }
}
