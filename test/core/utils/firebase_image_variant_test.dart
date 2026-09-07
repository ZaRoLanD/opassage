import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/core/utils/firebase_image_variant.dart';

void main() {
  const original =
      'https://firebasestorage.googleapis.com/v0/b/projet-opassage.firebasestorage.app/o/opassage%2Frooms%2Fphoto.jpg?alt=media&token=abc-123';

  test('sélectionne la plus petite variante suffisante', () {
    final result = FirebaseImageVariant.forDisplay(
      original,
      targetWidth: 310,
      targetHeight: 220,
    );

    expect(
      result,
      contains('opassage%2Frooms%2Fphoto_480x360.jpg'),
    );
    expect(result, contains('token=abc-123'));
  });

  test('sélectionne la miniature pour un petit affichage', () {
    final result = FirebaseImageVariant.forDisplay(
      original,
      targetWidth: 126,
      targetHeight: 126,
    );

    expect(result, contains('photo_200x200.jpg'));
  });

  test('laisse intacte une URL non Firebase', () {
    const external = 'https://cdn.example.com/photo.jpg';

    expect(
      FirebaseImageVariant.forDisplay(external, targetWidth: 200),
      external,
    );
  });

  test('ne redimensionne pas une variante une seconde fois', () {
    final variant = original.replaceFirst('photo.jpg', 'photo_200x200.jpg');

    expect(
      FirebaseImageVariant.forDisplay(variant, targetWidth: 100),
      variant,
    );
  });
}
