import 'package:flutter/material.dart';
import 'storefuse_brand.dart';

/// Displays the bundled Novacell logo consistently across the app.
class StoreLogo extends StatelessWidget {
  const StoreLogo({
    super.key,
    required this.logoUrl,
    this.height = 32,
    this.fallback,
  });

  final String? logoUrl;
  final double height;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    return fallback ?? NovacellLogo(height: height);
  }
}
