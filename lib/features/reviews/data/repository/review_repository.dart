import 'package:opassage/features/reviews/data/datasource/review_remote_datasource.dart';
import 'package:opassage/features/reviews/domain/models/review.dart';

class ReviewRepository {
  final ReviewRemoteDatasource _datasource;

  ReviewRepository(this._datasource);

  Future<List<ReviewSuggestion>> getSuggestions(int rating) async {
    final items = await _datasource.getSuggestions(rating);
    return items.map(ReviewSuggestion.fromJson).toList(growable: false);
  }

  Future<List<ReviewSuggestion>> getHostGuestSuggestions(int rating) async {
    final items = await _datasource.getHostGuestSuggestions(rating);
    return items.map(ReviewSuggestion.fromJson).toList(growable: false);
  }

  Future<Review> createReview({
    required String reservationId,
    required int rating,
    List<String> tags = const [],
    String? comment,
    bool exemplaryHost = false,
    bool safeHost = false,
  }) async {
    final json = await _datasource.createReview({
      'reservationId': reservationId,
      'rating': rating,
      'tags': tags,
      if (comment != null && comment.isNotEmpty) 'comment': comment,
      'exemplaryHost': exemplaryHost,
      'safeHost': safeHost,
    });
    return Review.fromJson(json);
  }

  Future<PendingReview?> getPending() async {
    final json = await _datasource.getPending();
    return json == null ? null : PendingReview.fromJson(json);
  }

  Future<List<Review>> getEstablishmentReviews(
    String establishmentId, {
    int page = 0,
    int size = 20,
  }) async {
    final items = await _datasource.getEstablishmentReviews(
      establishmentId,
      page: page,
      size: size,
    );
    return items.map(Review.fromJson).toList(growable: false);
  }
}
