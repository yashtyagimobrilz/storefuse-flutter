import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storefuse_app/core/widgets/storefuse_brand.dart';
import 'package:storefuse_app/features/bootstrap/bootstrap_provider.dart';
import 'package:storefuse_app/features/bootstrap/splash_screen.dart';
import 'package:storefuse_app/l10n/app_localizations.dart';

class _PendingBootstrapNotifier extends BootstrapNotifier {
  final _completer = Completer<BootstrapState>();

  @override
  Future<BootstrapState> build() => _completer.future;
}

void main() {
  testWidgets('StoreFuse lockup renders the shared mark and store label', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: StoreFuseBrandLockup(name: 'Example Store')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Example Store'), findsOneWidget);
    expect(find.bySemanticsLabel('Novacell'), findsOneWidget);
  });

  testWidgets('NovacellBrandLockup renders all-caps black NOVACELL wordmark in Montserrat', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              NovacellBrandLockup(),
              StoreFuseBrandLockup(name: 'Novacell'),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final texts = tester.widgetList<Text>(find.text('NOVACELL')).toList();
    expect(texts, hasLength(2));
    for (final widget in texts) {
      expect(widget.style?.color, Colors.black);
      expect(widget.style?.fontFamily, novacellWordmarkFontFamily);
      expect(widget.style?.fontWeight, FontWeight.w700);
    }
    final images = tester.widgetList<Image>(find.byType(Image)).toList();
    expect(images, hasLength(2));
    for (final img in images) {
      expect((img.image as AssetImage).assetName, novacellLogoAsset);
    }
  });

  testWidgets('SplashScreen displays circular icon and black uppercase NOVACELL', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bootstrapProvider.overrideWith(_PendingBootstrapNotifier.new),
        ],
        child: const MaterialApp(
          locale: Locale('it'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SplashScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('NOVACELL'), findsOneWidget);
    expect(find.text('Novacell'), findsNothing);
    final wordmark = tester.widget<Text>(find.text('NOVACELL'));
    expect(wordmark.style?.color, Colors.black);
    expect(wordmark.style?.fontFamily, novacellWordmarkFontFamily);
    expect(wordmark.style?.fontWeight, FontWeight.w700);
    expect(find.bySemanticsLabel('Novacell'), findsOneWidget);
    expect(find.text('Connessione al negozio in corso…'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
