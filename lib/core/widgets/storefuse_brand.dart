import 'package:flutter/material.dart';

class NovacellLogo extends StatelessWidget {
  const NovacellLogo({
    super.key,
    this.height = 32,
    this.fit = BoxFit.contain,
    this.onAppBar = false,
  });

  final double height;
  final BoxFit fit;
  final bool onAppBar;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final assetPath = (isDark || onAppBar)
        ? 'assets/branding/novacell_logo.webp'
        : 'assets/branding/novacell_logo_light.webp';

    return Semantics(
      label: 'Novacell',
      image: true,
      child: Image.asset(
        assetPath,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => NovacellMark(size: height),
      ),
    );
  }
}

class NovacellMark extends StatelessWidget {
  const NovacellMark({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Novacell',
      image: true,
      child: Image.asset(
        'assets/branding/novacell_mark.webp',
        width: size,
        height: size,
        fit: BoxFit.contain,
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
    if (trimmed.isEmpty || trimmed.toLowerCase().contains('novacell')) {
      return NovacellLogo(height: markSize, onAppBar: onAppBar);
    }

    final defaultStyle = onAppBar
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
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textStyle ?? defaultStyle,
          ),
        ),
      ],
    );
  }
}
