import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:docuoffline/main.dart';

void main() {
  testWidgets(
    'Android phone layout renders cleanly without overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const DocuOfflineApp());
      expect(tester.takeException(), isNull);
      expect(find.text('DocuOffline'), findsOneWidget);
      expect(find.text('100% Offline'), findsOneWidget);
      expect(find.text('Convert From'), findsOneWidget);
      expect(find.text('Convert To'), findsOneWidget);
      expect(find.text('Select file'), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'image input disables unsupported output formats',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const DocuOfflineApp());
      await tester.tap(find.text('JPG/PNG/HEIC'));
      await tester.pumpAndSettle();

      expect(find.text('Not supported'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets('open tab explains general file preview', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DocuOfflineApp());
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Open and preview files'), findsOneWidget);
    expect(find.text('Browse files'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('language can be switched between English and Hindi', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DocuOfflineApp());
    await tester.tap(find.byTooltip('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('हिन्दी').last);
    await tester.pumpAndSettle();

    expect(find.text('किस फ़ॉर्मैट से'), findsOneWidget);
    expect(find.text('फ़ाइल चुनें'), findsOneWidget);

    await tester.tap(find.byTooltip('भाषा'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();

    expect(find.text('Convert From'), findsOneWidget);
    expect(find.text('Select file'), findsOneWidget);
  });

  testWidgets(
    'iOS phone layout renders cleanly without overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const DocuOfflineApp());
      expect(tester.takeException(), isNull);
      expect(find.text('Convert From'), findsOneWidget);
      expect(find.text('Convert To'), findsOneWidget);
      expect(find.text('Select file'), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'compress tab switches between compress targets and decompress mode',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const DocuOfflineApp());
      await tester.tap(find.text('Compress'));
      await tester.pumpAndSettle();

      expect(find.text('Compress & extract offline'), findsOneWidget);
      expect(find.text('Add files'), findsOneWidget);
      expect(find.text('Archive'), findsOneWidget);
      expect(find.text('PDF'), findsOneWidget);
      expect(find.text('Image'), findsOneWidget);

      await tester.tap(find.text('Decompress'));
      await tester.pumpAndSettle();

      expect(find.text('Select archive'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'macOS desktop tab layout renders cleanly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const DocuOfflineApp());
      expect(tester.takeException(), isNull);
      expect(find.text('Convert From'), findsOneWidget);
      expect(find.text('Convert To'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );
}
