import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/cache/provider_cache.dart';
import 'package:opassage/features/hote/data/datasource/hote_remote_datasource.dart';
import 'package:opassage/features/hote/data/repository/hote_repository.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';

final hoteDatasourceProvider = Provider<HoteRemoteDatasource>((ref) {
  return HoteRemoteDatasource(ref.watch(dioProvider));
});

final hoteRepositoryProvider = Provider<HoteRepository>((ref) {
  return HoteRepository(ref.watch(hoteDatasourceProvider));
});

final hoteWalletBalanceProvider =
    FutureProvider.autoDispose<WalletBalance>((ref) {
  ref.cacheFor(const Duration(seconds: 30));
  return ref.watch(hoteRepositoryProvider).getWalletBalance();
});

final hoteDashboardProvider = FutureProvider.autoDispose<HostDashboard>((ref) {
  ref.cacheFor(const Duration(seconds: 30));
  return ref.watch(hoteRepositoryProvider).getDashboard();
});

final hoteWalletTransactionsProvider =
    FutureProvider.autoDispose<List<WalletTransaction>>((ref) {
  ref.cacheFor(const Duration(seconds: 30));
  return ref.watch(hoteRepositoryProvider).getWalletTransactions();
});

class WalletTransactionsPageState {
  final List<WalletTransaction> items;
  final int nextPage;
  final bool hasMore;
  final bool isLoadingMore;
  final Object? loadMoreError;

  const WalletTransactionsPageState({
    required this.items,
    required this.nextPage,
    required this.hasMore,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  WalletTransactionsPageState copyWith({
    List<WalletTransaction>? items,
    int? nextPage,
    bool? hasMore,
    bool? isLoadingMore,
    Object? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return WalletTransactionsPageState(
      items: items ?? this.items,
      nextPage: nextPage ?? this.nextPage,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError:
          clearLoadMoreError ? null : loadMoreError ?? this.loadMoreError,
    );
  }
}

class HoteWalletTransactionsPager
    extends AutoDisposeAsyncNotifier<WalletTransactionsPageState> {
  static const _pageSize = 20;

  @override
  Future<WalletTransactionsPageState> build() async {
    ref.cacheFor(const Duration(seconds: 30));
    final items = await ref
        .watch(hoteRepositoryProvider)
        .getWalletTransactions(page: 0, size: _pageSize);
    return WalletTransactionsPageState(
      items: items,
      nextPage: 1,
      hasMore: items.length == _pageSize,
    );
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData(current.copyWith(
      isLoadingMore: true,
      clearLoadMoreError: true,
    ));

    try {
      final items = await ref
          .read(hoteRepositoryProvider)
          .getWalletTransactions(page: current.nextPage, size: _pageSize);
      state = AsyncData(current.copyWith(
        items: [...current.items, ...items],
        nextPage: current.nextPage + 1,
        hasMore: items.length == _pageSize,
        isLoadingMore: false,
        clearLoadMoreError: true,
      ));
    } catch (error) {
      state = AsyncData(current.copyWith(
        isLoadingMore: false,
        loadMoreError: error,
      ));
    }
  }
}

final hoteWalletTransactionsPagerProvider = AutoDisposeAsyncNotifierProvider<
    HoteWalletTransactionsPager, WalletTransactionsPageState>(
  HoteWalletTransactionsPager.new,
);

final hoteWithdrawalMethodsProvider =
    FutureProvider.autoDispose<List<WithdrawalMethod>>((ref) {
  ref.cacheFor(const Duration(minutes: 10));
  return ref.watch(hoteRepositoryProvider).getWithdrawalMethods();
});

final hoteWithdrawalProfileProvider =
    FutureProvider.autoDispose<WithdrawalProfile>((ref) {
  return ref.watch(hoteRepositoryProvider).getWithdrawalProfile();
});

final hoteStatsProvider = FutureProvider.autoDispose<HostStats>((ref) {
  ref.cacheFor(const Duration(seconds: 30));
  return ref.watch(hoteRepositoryProvider).getStats();
});

final hoteEstablishmentsProvider =
    FutureProvider.autoDispose<List<HostEstablishment>>((ref) {
  ref.cacheFor(const Duration(minutes: 2));
  return ref.watch(hoteRepositoryProvider).getMyEstablishments(size: 100);
});

class HostEstablishmentsPageState {
  final List<HostEstablishment> items;
  final int nextPage;
  final bool hasMore;
  final bool isLoadingMore;
  final Object? loadMoreError;

  const HostEstablishmentsPageState({
    required this.items,
    required this.nextPage,
    required this.hasMore,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  HostEstablishmentsPageState copyWith({
    List<HostEstablishment>? items,
    int? nextPage,
    bool? hasMore,
    bool? isLoadingMore,
    Object? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return HostEstablishmentsPageState(
      items: items ?? this.items,
      nextPage: nextPage ?? this.nextPage,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError:
          clearLoadMoreError ? null : loadMoreError ?? this.loadMoreError,
    );
  }
}

class HoteEstablishmentsPager
    extends AutoDisposeAsyncNotifier<HostEstablishmentsPageState> {
  static const _pageSize = 20;

  @override
  Future<HostEstablishmentsPageState> build() async {
    ref.cacheFor(const Duration(minutes: 2));
    final items = await ref
        .watch(hoteRepositoryProvider)
        .getMyEstablishments(page: 0, size: _pageSize);
    return HostEstablishmentsPageState(
      items: items,
      nextPage: 1,
      hasMore: items.length == _pageSize,
    );
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData(current.copyWith(
      isLoadingMore: true,
      clearLoadMoreError: true,
    ));

    try {
      final items = await ref
          .read(hoteRepositoryProvider)
          .getMyEstablishments(page: current.nextPage, size: _pageSize);
      state = AsyncData(current.copyWith(
        items: [...current.items, ...items],
        nextPage: current.nextPage + 1,
        hasMore: items.length == _pageSize,
        isLoadingMore: false,
        clearLoadMoreError: true,
      ));
    } catch (error) {
      state = AsyncData(current.copyWith(
        isLoadingMore: false,
        loadMoreError: error,
      ));
    }
  }
}

final hoteEstablishmentsPagerProvider = AutoDisposeAsyncNotifierProvider<
    HoteEstablishmentsPager, HostEstablishmentsPageState>(
  HoteEstablishmentsPager.new,
);

final hoteEstablishmentDetailProvider =
    FutureProvider.autoDispose.family<HostEstablishment, String>((ref, id) {
  ref.cacheFor(const Duration(minutes: 2));
  return ref.watch(hoteRepositoryProvider).getEstablishment(id);
});

final hoteReservationsProvider =
    FutureProvider.autoDispose<List<HostReservation>>((ref) {
  ref.cacheFor(const Duration(seconds: 30));
  return ref.watch(hoteRepositoryProvider).getReservations();
});

class HostReservationsPageState {
  final List<HostReservation> items;
  final int nextPage;
  final bool hasMore;
  final bool isLoadingMore;
  final Object? loadMoreError;

  const HostReservationsPageState({
    required this.items,
    required this.nextPage,
    required this.hasMore,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  HostReservationsPageState copyWith({
    List<HostReservation>? items,
    int? nextPage,
    bool? hasMore,
    bool? isLoadingMore,
    Object? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return HostReservationsPageState(
      items: items ?? this.items,
      nextPage: nextPage ?? this.nextPage,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError:
          clearLoadMoreError ? null : loadMoreError ?? this.loadMoreError,
    );
  }
}

typedef HostReservationQuery = ({String? status, String search});

class HoteReservationsPager extends AutoDisposeFamilyAsyncNotifier<
    HostReservationsPageState, HostReservationQuery> {
  static const _pageSize = 20;
  late HostReservationQuery _query;

  @override
  Future<HostReservationsPageState> build(HostReservationQuery query) async {
    _query = query;
    ref.cacheFor(const Duration(seconds: 30));
    final items = await ref.watch(hoteRepositoryProvider).getReservations(
          page: 0,
          size: _pageSize,
          status: query.status,
          search: query.search,
        );
    return HostReservationsPageState(
      items: items,
      nextPage: 1,
      hasMore: items.length == _pageSize,
    );
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.isLoadingMore || !current.hasMore) return;
    final query = _query;

    state = AsyncData(current.copyWith(
      isLoadingMore: true,
      clearLoadMoreError: true,
    ));

    try {
      final items = await ref.read(hoteRepositoryProvider).getReservations(
            page: current.nextPage,
            size: _pageSize,
            status: query.status,
            search: query.search,
          );
      state = AsyncData(current.copyWith(
        items: [...current.items, ...items],
        nextPage: current.nextPage + 1,
        hasMore: items.length == _pageSize,
        isLoadingMore: false,
        clearLoadMoreError: true,
      ));
    } catch (error) {
      state = AsyncData(current.copyWith(
        isLoadingMore: false,
        loadMoreError: error,
      ));
    }
  }
}

final hoteReservationsPagerProvider = AutoDisposeAsyncNotifierProviderFamily<
    HoteReservationsPager, HostReservationsPageState, HostReservationQuery>(
  HoteReservationsPager.new,
);

final hoteRoomsProvider = FutureProvider.autoDispose<List<HostRoom>>((ref) {
  ref.cacheFor(const Duration(minutes: 2));
  return ref.watch(hoteRepositoryProvider).getMyRooms();
});

class HostRoomsPageState {
  final List<HostRoom> items;
  final int nextPage;
  final bool hasMore;
  final bool isLoadingMore;
  final Object? loadMoreError;

  const HostRoomsPageState({
    required this.items,
    required this.nextPage,
    required this.hasMore,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  HostRoomsPageState copyWith({
    List<HostRoom>? items,
    int? nextPage,
    bool? hasMore,
    bool? isLoadingMore,
    Object? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return HostRoomsPageState(
      items: items ?? this.items,
      nextPage: nextPage ?? this.nextPage,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError:
          clearLoadMoreError ? null : loadMoreError ?? this.loadMoreError,
    );
  }
}

class HoteRoomsPager extends AutoDisposeAsyncNotifier<HostRoomsPageState> {
  static const _pageSize = 20;

  @override
  Future<HostRoomsPageState> build() async {
    ref.cacheFor(const Duration(minutes: 2));
    final items = await ref
        .watch(hoteRepositoryProvider)
        .getMyRooms(page: 0, size: _pageSize);
    return HostRoomsPageState(
      items: items,
      nextPage: 1,
      hasMore: items.length == _pageSize,
    );
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData(current.copyWith(
      isLoadingMore: true,
      clearLoadMoreError: true,
    ));

    try {
      final items = await ref
          .read(hoteRepositoryProvider)
          .getMyRooms(page: current.nextPage, size: _pageSize);
      state = AsyncData(current.copyWith(
        items: [...current.items, ...items],
        nextPage: current.nextPage + 1,
        hasMore: items.length == _pageSize,
        isLoadingMore: false,
        clearLoadMoreError: true,
      ));
    } catch (error) {
      state = AsyncData(current.copyWith(
        isLoadingMore: false,
        loadMoreError: error,
      ));
    }
  }
}

final hoteRoomsPagerProvider =
    AutoDisposeAsyncNotifierProvider<HoteRoomsPager, HostRoomsPageState>(
  HoteRoomsPager.new,
);

final establishmentFeaturesProvider =
    FutureProvider.autoDispose<List<EstablishmentFeatureOption>>((ref) {
  ref.cacheFor(const Duration(minutes: 10));
  return ref.watch(hoteRepositoryProvider).getEstablishmentFeatures();
});

final roomFeaturesProvider =
    FutureProvider.autoDispose<List<RoomFeatureOption>>((ref) {
  ref.cacheFor(const Duration(minutes: 10));
  return ref.watch(hoteRepositoryProvider).getRoomFeatures();
});
