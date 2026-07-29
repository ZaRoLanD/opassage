import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/room/data/datasource/room_remote_datasource.dart';
import 'package:opassage/features/room/data/dto/room_detail_dto.dart';
import 'package:opassage/features/room/data/repository/room_repository.dart';

void main() {
  test('conserve la quantite recue dans le detail de chambre', () async {
    final repository = RoomRepository(
      _FakeRoomRemoteDatasource(
        const RoomDetailDto(
          id: 'room-1',
          establishmentId: 'establishment-1',
          name: 'Chambre test',
          capacity: 3,
          quantity: 7,
        ),
      ),
    );

    final room = await repository.getRoomById('room-1');

    expect(room.capacity, 3);
    expect(room.quantity, 7);
  });
}

class _FakeRoomRemoteDatasource extends RoomRemoteDatasource {
  final RoomDetailDto response;

  _FakeRoomRemoteDatasource(this.response) : super(Dio());

  @override
  Future<RoomDetailDto> getRoomById(String roomId) async => response;
}
