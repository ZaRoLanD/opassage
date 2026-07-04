import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/features/promocodes/data/datasource/promo_code_remote_datasource.dart';
import 'package:opassage/features/promocodes/data/repository/promo_code_repository.dart';
import 'package:opassage/features/promocodes/domain/models/promo_code.dart';
import 'package:opassage/features/promocodes/domain/models/promo_code_usage.dart';

final promoCodeDatasourceProvider = Provider<PromoCodeRemoteDatasource>((ref) {
  return PromoCodeRemoteDatasource(ref.watch(dioProvider));
});

final promoCodeRepositoryProvider = Provider<PromoCodeRepository>((ref) {
  return PromoCodeRepository(ref.watch(promoCodeDatasourceProvider));
});

final myPromoCodesProvider = FutureProvider.autoDispose<List<PromoCode>>((ref) {
  return ref.watch(promoCodeRepositoryProvider).getMyPromoCodes();
});

final myPromoCodeHistoryProvider =
    FutureProvider.autoDispose<List<PromoCodeUsage>>((ref) {
  return ref.watch(promoCodeRepositoryProvider).getMyHistory();
});
