import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/cache/provider_cache.dart';
import 'package:opassage/features/sponsorship/data/datasource/sponsorship_remote_datasource.dart';
import 'package:opassage/features/sponsorship/data/repository/sponsorship_repository.dart';
import 'package:opassage/features/sponsorship/domain/models/active_sponsorship.dart';
import 'package:opassage/features/sponsorship/domain/models/sponsorship_models.dart';

final sponsorshipDatasourceProvider =
    Provider<SponsorshipRemoteDatasource>((ref) {
  return SponsorshipRemoteDatasource(ref.watch(dioProvider));
});

final sponsorshipRepositoryProvider = Provider<SponsorshipRepository>((ref) {
  return SponsorshipRepository(ref.watch(sponsorshipDatasourceProvider));
});

final activeSponsorshipsProvider =
    FutureProvider.autoDispose<List<ActiveSponsorship>>((ref) {
  ref.cacheFor(const Duration(minutes: 2));
  return ref.watch(sponsorshipRepositoryProvider).getActiveSponsorships();
});

final sponsorshipAvailabilityProvider = FutureProvider.autoDispose
    .family<List<SponsorshipAvailability>, SponsorshipPeriod>((ref, period) {
  ref.cacheFor(const Duration(seconds: 30));
  return ref.watch(sponsorshipRepositoryProvider).getAvailability(
        year: period.year,
        month: period.month,
      );
});

final mySponsorshipsProvider =
    FutureProvider.autoDispose<List<HostSponsorship>>((ref) {
  ref.cacheFor(const Duration(minutes: 1));
  return ref.watch(sponsorshipRepositoryProvider).getMySponsorships();
});
