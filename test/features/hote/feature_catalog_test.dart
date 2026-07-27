import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';

void main() {
  const featureJson = {
    'id': 'feature-1',
    'categoryId': 'category-1',
    'categoryName': 'Literie',
    'name': 'Type de lit',
    'valueType': 'SELECT',
    'options': [
      {'id': 'option-1', 'value': 'Lit simple'},
      {'id': 'option-2', 'value': 'Lit double'},
    ],
  };

  test('establishment feature keeps its category, type and options', () {
    final feature = EstablishmentFeatureOption.fromJson(featureJson);

    expect(feature.categoryId, 'category-1');
    expect(feature.categoryName, 'Literie');
    expect(feature.valueType, 'SELECT');
    expect(
      feature.options.map((option) => option.value),
      ['Lit simple', 'Lit double'],
    );
  });

  test('room feature keeps its category, type and options', () {
    final feature = RoomFeatureOption.fromJson(featureJson);

    expect(feature.categoryId, 'category-1');
    expect(feature.categoryName, 'Literie');
    expect(feature.valueType, 'SELECT');
    expect(
      feature.options.map((option) => option.value),
      ['Lit simple', 'Lit double'],
    );
  });
}
