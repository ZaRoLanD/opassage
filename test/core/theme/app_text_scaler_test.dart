import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/core/theme/app_theme.dart';

void main() {
  test('réduit les polices de quinze pour cent par défaut', () {
    const scaler = AppTextScaler(TextScaler.linear(1));

    expect(scaler.scale(20), 17);
  });

  test("préserve proportionnellement le réglage d'accessibilité système", () {
    const scaler = AppTextScaler(TextScaler.linear(1.5));

    expect(scaler.scale(20), 25.5);
  });
}
