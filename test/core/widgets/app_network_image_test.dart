import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/core/widgets/app_network_image.dart';

void main() {
  testWidgets('affiche le fallback lorsque l URL est absente', (tester) async {
    const fallbackKey = Key('image-fallback');

    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(
          width: 120,
          height: 90,
          child: AppNetworkImage(
            imageUrl: null,
            fallback: ColoredBox(
              key: fallbackKey,
              color: Colors.grey,
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(fallbackKey), findsOneWidget);
  });
}
