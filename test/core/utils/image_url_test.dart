import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/core/utils/image_url.dart';

void main() {
  group('ImageUrl.resolve', () {
    test('préserve le jeton de téléchargement Firebase Storage', () {
      const firebaseUrl =
          'https://firebasestorage.googleapis.com/v0/b/opassage/o/'
          'rooms%2Froom-1%2Fcover.jpg?alt=media&token=secret-token';

      expect(ImageUrl.resolve(firebaseUrl), firebaseUrl);
    });

    test('retourne null pour une URL vide', () {
      expect(ImageUrl.resolve('  '), isNull);
    });
  });
}
