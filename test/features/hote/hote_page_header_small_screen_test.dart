import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/hote/presentation/widgets/hote_page_header.dart';
import 'package:opassage/core/theme/app_theme.dart';

void main() {
  testWidgets('le titre long reste entier dans un en-tête étroit',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final systemScale in [1.0, 1.5]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: AppTextScaler(TextScaler.linear(systemScale)),
                ),
                child: HotePageHeader(
                  title: 'Aide et gestion de compte',
                  onBack: () {},
                ),
              ),
            ),
          ),
        ),
      );

      final title = tester.widget<Text>(find.text('Aide et gestion de compte'));
      expect(title.maxLines, isNull);
      expect(title.overflow, isNull);
      expect(tester.takeException(), isNull);
    }
  });
}
