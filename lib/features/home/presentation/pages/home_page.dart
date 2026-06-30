import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/home/presentation/providers/home_notifier.dart';
import 'package:opassage/features/home/presentation/widgets/home_bottom_nav_bar.dart';
import 'package:opassage/features/home/presentation/widgets/home_header.dart';
import 'package:opassage/features/home/presentation/widgets/popular_rooms_section.dart';
import 'package:opassage/features/home/presentation/widgets/promo_section.dart';
import 'package:opassage/features/home/presentation/widgets/search_section.dart';
import 'package:opassage/features/security/biometric_dialog.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _currentTab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      BiometricSetupDialog.showIfNeeded(context, ref);
    });
  }

  Future<void> _onRefresh() async {
    final homeState = ref.read(homeNotifierProvider);
    await ref
        .read(homeNotifierProvider.notifier)
        .loadRooms(type: homeState.selectedType);
  }

  @override
  Widget build(BuildContext context) {
    final sessionManager = ref.read(sessionManagerProvider);
    final firstName = sessionManager.currentUser?.firstName ?? 'vous';
    final homeState = ref.watch(homeNotifierProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: Column(
        children: [
          HomeHeader(firstName: firstName),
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
                      selectedType: homeState.selectedType,
                      onTypeSelected: (type) => ref
                          .read(homeNotifierProvider.notifier)
                          .filterByType(type),
                    ),
                    const SizedBox(height: 24),
                    const PromoSection(),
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
        onTap: (index) => setState(() => _currentTab = index),
      ),
    );
  }
}
