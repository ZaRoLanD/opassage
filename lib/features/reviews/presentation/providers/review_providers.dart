import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/features/reviews/data/datasource/review_remote_datasource.dart';
import 'package:opassage/features/reviews/data/repository/review_repository.dart';
import 'package:opassage/features/reviews/domain/models/review.dart';

final reviewDatasourceProvider = Provider<ReviewRemoteDatasource>((ref) {
  return ReviewRemoteDatasource(ref.watch(dioProvider));
});

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  return ReviewRepository(ref.watch(reviewDatasourceProvider));
});

final pendingReviewProvider = FutureProvider.autoDispose<PendingReview?>((ref) {
  return ref.watch(reviewRepositoryProvider).getPending();
});

final reviewSuggestionsProvider = FutureProvider.autoDispose
    .family<List<ReviewSuggestion>, int>((ref, rating) {
  return ref.watch(reviewRepositoryProvider).getSuggestions(rating);
});

final hostGuestReviewSuggestionsProvider = FutureProvider.autoDispose
    .family<List<ReviewSuggestion>, int>((ref, rating) {
  return ref.watch(reviewRepositoryProvider).getHostGuestSuggestions(rating);
});

final establishmentReviewsProvider = FutureProvider.autoDispose
    .family<List<Review>, String>((ref, establishmentId) {
  return ref
      .watch(reviewRepositoryProvider)
      .getEstablishmentReviews(establishmentId);
});
