import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/home/data/datasource/home_remote_datasource.dart';
import 'package:opassage/features/home/data/dto/room_search_item_dto.dart';
import 'package:opassage/features/home/domain/models/home_room.dart';
import 'package:opassage/features/search/data/datasource/search_remote_datasource.dart';
import 'package:opassage/features/search/data/repository/search_repository.dart';

void main() {
  test('le cache conserve une List<HomeRoom> concrètement typée', () async {
    final repository = SearchRepository(
      _FakeSearchRemoteDatasource(),
      _FakeHomeRemoteDatasource(),
    );

    final first = await repository.searchRooms(
      city: 'Yamoussoukro',
      neighborhood: 'Assabou',
      type: 'HOTEL',
    );
    final cached = await repository.searchRooms(
      city: 'Yamoussoukro',
      neighborhood: 'Assabou',
      type: 'HOTEL',
    );

    expect(first, isA<List<HomeRoom>>());
    expect(cached, isA<List<HomeRoom>>());
    expect(cached.single.establishmentLatitude, 6.8297084);
  });
}

class _FakeSearchRemoteDatasource extends SearchRemoteDatasource {
  _FakeSearchRemoteDatasource() : super(Dio());
}

class _FakeHomeRemoteDatasource extends HomeRemoteDatasource {
  _FakeHomeRemoteDatasource() : super(Dio());

  @override
  Future<RoomSearchPageDto> searchRooms({
    String? city,
    String? type,
    String? neighborhood,
    int page = 0,
    int size = 10,
  }) async {
    return const RoomSearchPageDto(
      content: [
        RoomSearchItemDto(
          roomId: 'room-1',
          roomName: 'Chambre test',
          establishmentId: 'establishment-1',
          establishmentName: 'Hôtel test',
          establishmentType: 'HOTEL',
          city: 'Yamoussoukro',
          neighborhood: 'Assabou',
          establishmentLatitude: 6.8297084,
          establishmentLongitude: -5.2626834,
        ),
      ],
    );
  }
}
