import 'package:opassage/features/home/domain/models/home_room.dart';

class HomePromotion {
  final String id;
  final String title;
  final String? description;
  final String? imageUrl;
  final String? badgeLabel;
  final List<HomeRoom> rooms;

  const HomePromotion({
    required this.id,
    required this.title,
    this.description,
    this.imageUrl,
    this.badgeLabel,
    this.rooms = const [],
  });

  HomeRoom? get mainRoom => rooms.isEmpty ? null : rooms.first;
}
