import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:opassage/features/booking/data/datasource/reservation_remote_datasource.dart';
import 'package:opassage/features/booking/data/repository/reservation_repository.dart';
import 'package:opassage/features/booking/domain/models/reservation.dart';
import 'package:opassage/features/booking/presentation/providers/booking_notifier.dart';
import 'package:opassage/features/history/presentation/pages/history_page.dart';

class _HistoryRepository extends ReservationRepository {
  _HistoryRepository() : super(ReservationRemoteDatasource(Dio()));

  @override
  Future<List<Reservation>> getMyReservations() async => [_expiredReservation];
}

final _expiredReservation = Reservation(
  id: 'reservation-id',
  reservationNumber: 'RESA-2026-000001-TRES-LONGUE',
  roomId: 'room-id',
  roomName: 'Suite avec un nom volontairement très long',
  establishmentName: 'Établissement au nom particulièrement long',
  pricingType: 'LONG_STAY',
  durationValue: 2,
  checkInAt: DateTime(2026, 9, 20, 14),
  checkOutAt: DateTime(2026, 9, 22, 12),
  guestCount: 2,
  totalAmount: 125000,
  depositAmount: 25000,
  remainingAmount: 100000,
  status: 'EXPIRED',
  createdAt: DateTime(2026, 9, 18, 10, 30),
);

Future<void> _pumpHistory(
  WidgetTester tester, {
  required double width,
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 800);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        reservationRepositoryProvider.overrideWithValue(_HistoryRepository()),
      ],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: const HistoryPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  testWidgets('les cartes Historique tiennent sur un écran de 320 px',
      (tester) async {
    await _pumpHistory(tester, width: 320);

    expect(find.text('Annulée automatiquement'), findsOneWidget);
    expect(find.text('RESA-2026-000001-TRES-LONGUE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Historique reste lisible à 360 px avec le texte agrandi',
      (tester) async {
    await _pumpHistory(tester, width: 360, textScale: 1.3);

    expect(find.text('Annulée automatiquement'), findsOneWidget);
    expect(find.text('Historique'), findsAtLeastNWidgets(1));
    expect(tester.takeException(), isNull);
  });
}
