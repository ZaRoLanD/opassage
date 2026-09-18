import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/hote/data/datasource/hote_remote_datasource.dart';
import 'package:opassage/features/hote/data/repository/hote_repository.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';

class _FakeReservationsRepository extends HoteRepository {
  _FakeReservationsRepository() : super(HoteRemoteDatasource(Dio()));

  final calls = <(int, String?, String?)>[];

  @override
  Future<List<HostReservation>> getReservations({
    int page = 0,
    int size = 20,
    String? status,
    String? search,
  }) async {
    calls.add((page, status, search));
    if (page != 0) return const [];
    return List.generate(
      size,
      (index) => HostReservation(
        id: '$index',
        reservationNumber: 'RES-$index',
        roomName: 'Chambre',
        establishmentName: 'Hôtel',
        opasseurName: 'Alice',
        status: 'CONFIRMED',
        totalAmount: 10000,
        paidAmount: 5000,
      ),
    );
  }
}

void main() {
  test('les filtres sont envoyés au serveur avant la pagination', () async {
    RequestOptions? captured;
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(
        onRequest: (options, handler) {
          captured = options;
          handler.resolve(Response(
            requestOptions: options,
            data: {
              'success': true,
              'data': {'content': <Object>[]},
            },
          ));
        },
      ));

    final results = await HoteRemoteDatasource(dio).getReservations(
      page: 2,
      size: 20,
      status: 'CONFIRMED',
      search: '  Alice  ',
    );

    expect(results, isEmpty);
    expect(captured?.path, '/reservations/host');
    expect(captured?.queryParameters, containsPair('page', 2));
    expect(captured?.queryParameters, containsPair('size', 20));
    expect(captured?.queryParameters, containsPair('status', 'CONFIRMED'));
    expect(captured?.queryParameters, containsPair('q', 'Alice'));
  });

  test('la page suivante conserve le statut et la recherche', () async {
    final repository = _FakeReservationsRepository();
    final container = ProviderContainer(overrides: [
      hoteRepositoryProvider.overrideWithValue(repository),
    ]);
    addTearDown(container.dispose);
    const query = (status: 'CONFIRMED', search: 'Alice');
    final provider = hoteReservationsPagerProvider(query);

    final firstPage = await container.read(provider.future);
    expect(firstPage.items, hasLength(20));
    expect(firstPage.hasMore, isTrue);

    await container.read(provider.notifier).loadMore();

    expect(repository.calls, [
      (0, 'CONFIRMED', 'Alice'),
      (1, 'CONFIRMED', 'Alice'),
    ]);
    expect(container.read(provider).valueOrNull?.hasMore, isFalse);
  });
}
