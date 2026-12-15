import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

/// Dev entry: default base URL `https://novapp.mobrilz.ai` (Android emulator → host localhost).
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: StoreFuseApp()));
}
