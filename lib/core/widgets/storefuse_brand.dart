import 'package:flutter/material.dart';

/// Path to the bundled Novacell logo asset used across the app.
const String novacellLogoAsset = 'assets/branding/novacell_logo.jpeg';

/// Bundled geometric sans-serif family matching the official NOVACELL wordmark.
const String novacellWordmarkFontFamily = 'Montserrat';

/// Builds a [TextStyle] matching the official uppercase NOVACELL wordmark.
TextStyle novacellWordmarkTextStyle(
  BuildContext context, {
  double fontSize = 28,
  double letterSpacing = 1.2,
  Color? color,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return TextStyle(
    fontFamily: novacellWordmarkFontFamily,
    fontSize: fontSize,
    fontWeight: FontWeight.w700,
    letterSpacing: letterSpacing,
    height: 1.0,
    color: color ?? (isDark ? Colors.white : Colors.black),
  );
}

/// Displays the circular Novacell logo clipped cleanly without JPEG corner artifacts.
class NovacellLogo extends StatelessWidget {
  const NovacellLogo({
    super.key,
    this.height = 32,
    this.fit = BoxFit.cover,
    this.onAppBar = false,
  });

  final double height;
  final BoxFit fit;
  final bool onAppBar;

  @override
  Widget build(BuildContext context) {
    return NovacellMark(size: height, fit: fit);
  }
}

/// Square circular-clipped Novacell emblem used in headers, badges, and auth screens.
class NovacellMark extends StatelessWidget {
  const NovacellMark({
    super.key,
    this.size = 32,
    this.fit = BoxFit.cover,
  });

  final double size;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Novacell',
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: ClipOval(
          child: Image.asset(
            novacellLogoAsset,
            width: size,
            height: size,
            fit: fit,
          ),
        ),
      ),
    );
  }
}

/// Backwards compatibility alias for [NovacellMark].
typedef StoreFuseMark = NovacellMark;

class StoreFuseBrandLockup extends StatelessWidget {
  const StoreFuseBrandLockup({
    super.key,
    required this.name,
    this.markSize = 32,
    this.textStyle,
    this.onAppBar = false,
  });

  final String name;
  final double markSize;
  final TextStyle? textStyle;
  final bool onAppBar;

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return NovacellLogo(height: markSize, onAppBar: onAppBar);
    }

    final isStandaloneNovacell =
        !onAppBar && trimmed.toLowerCase() == 'novacell';
    final displayText = isStandaloneNovacell ? 'NOVACELL' : name;
    final defaultStyle = isStandaloneNovacell
        ? novacellWordmarkTextStyle(
            context,
            fontSize: textStyle?.fontSize ?? 22,
            letterSpacing: textStyle?.letterSpacing ?? 1.0,
            color:
                Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black,
          )
        : onAppBar
        ? const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          )
        : Theme.of(context).textTheme.titleMedium;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        NovacellMark(size: markSize),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            displayText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: isStandaloneNovacell ? defaultStyle : (textStyle ?? defaultStyle),
          ),
        ),
      ],
    );
  }
}

/// Circular [NovacellMark] paired with the official uppercase `NOVACELL`
/// wordmark in black (or white on dark surfaces).
class NovacellBrandLockup extends StatelessWidget {
  const NovacellBrandLockup({
    super.key,
    this.markSize = 64,
    this.fontSize = 28,
  });

  final double markSize;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return StoreFuseBrandLockup(
      name: 'NOVACELL',
      markSize: markSize,
      textStyle: novacellWordmarkTextStyle(context, fontSize: fontSize),
    );
  }
}
