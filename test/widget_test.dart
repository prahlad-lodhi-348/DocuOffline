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
      expect(find.text('Photo → Word'), findsOneWidget);
      expect(find.text('PDF → Word'), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'iOS phone layout renders cleanly without overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const DocuOfflineApp());
      expect(tester.takeException(), isNull);
      expect(find.text('Convert to Word'), findsOneWidget);
      expect(find.text('Photo → Word'), findsOneWidget);
      expect(find.text('PDF → Word'), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'macOS desktop layout renders split workspace cleanly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const DocuOfflineApp());
      expect(tester.takeException(), isNull);
      expect(find.text('macOS'), findsOneWidget);
      expect(find.text('Session Files'), findsOneWidget);
      expect(find.text('Photo → Word'), findsOneWidget);
      expect(find.text('PDF → Word'), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );
}
