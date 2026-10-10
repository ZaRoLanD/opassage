import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/widgets/double_back_to_exit.dart';
import 'package:opassage/features/auth/presentation/providers/auth_notifier.dart';
import 'package:opassage/features/home/presentation/providers/home_notifier.dart';
import 'package:opassage/features/home/presentation/widgets/home_bottom_nav_bar.dart';
import 'package:opassage/features/home/presentation/widgets/home_header.dart';
import 'package:opassage/features/home/presentation/widgets/popular_rooms_section.dart';
import 'package:opassage/features/home/presentation/widgets/promo_section.dart';
import 'package:opassage/features/home/presentation/widgets/search_section.dart';
import 'package:opassage/features/notifications/presentation/providers/notification_providers.dart';
import 'package:opassage/features/profile/premium_subscriptions_provider.dart';
import 'package:opassage/features/reviews/presentation/providers/review_providers.dart';
import 'package:opassage/features/reviews/domain/models/review.dart';
import 'package:opassage/features/reviews/data/review_prompt_tracker.dart';
import 'package:opassage/features/security/biometric_dialog.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage>
    with WidgetsBindingObserver {
  int _currentTab = 0;
  bool _isUploadingProfilePhoto = false;
  PendingReview? _pendingReview;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      BiometricSetupDialog.showIfNeeded(context, ref);
      _checkPendingReview();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(premiumSubscriptionsProvider);
    }
  }

  Future<void> _checkPendingReview() async {
    try {
      final pending = await ref.read(pendingReviewProvider.future);
      if (!mounted) return;
      setState(() => _pendingReview = pending);
      if (pending == null) return;

      final userId = ref.read(sessionManagerProvider).currentUser?.id;
      if (userId == null) return;
      final shouldPrompt = await ReviewPromptTracker().claimAutomaticPrompt(
        userId: userId,
        reservationId: pending.reservationId,
      );
      if (shouldPrompt && mounted) await _openPendingReview(pending);
    } catch (_) {
      // Non bloquant pour l'accueil si l'appel échoue.
    }
  }

  Future<void> _openPendingReview(PendingReview pending) async {
    await context.push(AppRoutes.rateStay, extra: pending);
    if (!mounted) return;
    ref.invalidate(pendingReviewProvider);
    try {
      final next = await ref.read(pendingReviewProvider.future);
      if (mounted) setState(() => _pendingReview = next);
    } catch (_) {
      // Le rappel reste disponible si l'actualisation échoue.
    }
  }

  Future<void> _onRefresh() async {
    final homeState = ref.read(homeNotifierProvider);
    final userId = ref.read(sessionManagerProvider).currentUser?.id ?? '';
    ref.invalidate(unreadNotificationCountProvider);
    await Future.wait([
      ref
          .read(homeNotifierProvider.notifier)
          .loadRooms(type: homeState.selectedType),
      ref.refresh(unreadNotificationCountProvider.future),
      ref.refresh(premiumSubscriptionsProvider(userId).future),
    ]);
  }

  Future<void> _uploadProfilePhoto() async {
    if (_isUploadingProfilePhoto) return;

    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (image == null) return;

    setState(() => _isUploadingProfilePhoto = true);
    try {
      await ref.read(authRepositoryProvider).uploadProfilePhoto(image.path);
      if (!mounted) return;
      setState(() => _isUploadingProfilePhoto = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo de profil mise à jour')),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isUploadingProfilePhoto = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible de mettre à jour la photo'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionManager = ref.read(sessionManagerProvider);
    final currentUser = sessionManager.currentUser;
    final firstName = currentUser?.firstName ?? 'vous';
    final homeState = ref.watch(homeNotifierProvider);

    return DoubleBackToExit(
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F5F5),
        body: Column(
          children: [
            HomeHeader(
              userId: currentUser?.id ?? '',
              firstName: firstName,
              profilePhotoUrl: currentUser?.profilePhotoUrl,
              onUploadProfilePhoto: _uploadProfilePhoto,
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _onRefresh,
                color: AppColors.primary,
                backgroundColor: AppColors.white,
                child: SingleChildScrollView(
                  // AlwaysScrollableScrollPhysics permet le pull-to-refresh
                  // même quand le contenu ne dépasse pas l'écran
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    children: [
                      const SizedBox(height: 16),
                      SearchSection(
                        onTypeSelected: (type) =>
                            context.push(AppRoutes.search, extra: type),
                      ),
                      if (_pendingReview case final pending?) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                          child: Card(
                            child: ListTile(
                              leading: const Icon(Icons.star_outline,
                                  color: AppColors.primary),
                              title: const Text('Séjour terminé'),
                              subtitle: Text(
                                'Donner un avis sur ${pending.establishmentName}',
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => _openPendingReview(pending),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      PromoSection(
                        promotions: homeState.promotions,
                        isLoading: homeState.isLoadingPromotions,
                      ),
                      const SizedBox(height: 24),
                      const PopularRoomsSection(),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: HomeBottomNavBar(
          currentIndex: _currentTab,
          onTap: (index) {
            if (index == 1) {
              context.go(AppRoutes.orders);
              return;
            }
            if (index == 2) {
              context.go(AppRoutes.history);
              return;
            }
            if (index == 3) {
              context.go(AppRoutes.favorites);
              return;
            }
            if (index == 4) {
              context.go(AppRoutes.profile);
              return;
            }
            setState(() => _currentTab = index);
          },
        ),
      ),
    );
  }
}
