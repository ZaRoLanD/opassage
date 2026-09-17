import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/hote/presentation/pages/hote_home_page.dart';
import 'package:opassage/features/hote/presentation/pages/hote_profile_menu_page.dart';
import 'package:opassage/features/hote/presentation/pages/hote_reservations_page.dart';
import 'package:opassage/features/hote/presentation/pages/hote_wallet_page.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';
import 'package:opassage/features/hote/presentation/widgets/hote_bottom_nav_bar.dart';

/// Coquille du côté Hôte : bottom nav persistante + onglets.
/// Le Scanner (index 2) est une page plein écran poussée par-dessus
/// (la caméra n'a pas à vivre dans un IndexedStack), et le Profil
/// (index 4) réutilise la page profil existante.
class HoteShellPage extends ConsumerStatefulWidget {
  final int initialIndex;
  final String? initialFilter;
  final String? navigationToken;

  const HoteShellPage({
    super.key,
    this.initialIndex = 0,
    this.initialFilter,
    this.navigationToken,
  });

  @override
  ConsumerState<HoteShellPage> createState() => _HoteShellPageState();
}

class _HoteShellPageState extends ConsumerState<HoteShellPage> {
  late int _index = widget.initialIndex;
  late String? _reservationsFilter = widget.initialFilter;
  int _reservationsRequest = 0;
  DateTime? _lastBackPress;
  bool _scannerOpen = false;

  @override
  void didUpdateWidget(covariant HoteShellPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final notificationNavigation =
        oldWidget.navigationToken != widget.navigationToken;
    if (oldWidget.initialIndex != widget.initialIndex ||
        notificationNavigation) {
      _index = widget.initialIndex;
      if (_index == 1) {
        ref.invalidate(hoteReservationsPagerProvider);
      }
    }
    if (widget.initialFilter != oldWidget.initialFilter ||
        notificationNavigation) {
      _reservationsFilter = widget.initialFilter;
      _reservationsRequest++;
      if (_index == 1) {
        ref.invalidate(hoteReservationsPagerProvider);
      }
    }
  }

  void _openReservations(String? filter) {
    ref.invalidate(hoteReservationsPagerProvider);
    setState(() {
      _index = 1;
      _reservationsFilter = filter;
      _reservationsRequest++;
    });
  }

  void _onTap(int index) async {
    if (index == 2) {
      if (_scannerOpen) return;
      _scannerOpen = true;
      try {
        await context.push(AppRoutes.hoteScanner);
      } finally {
        _scannerOpen = false;
      }
      return;
    }
    if (index == 1) {
      _openReservations(null);
      return;
    }
    if (index == 4) {
      setState(() => _index = index);
      return;
    }
    setState(() => _index = index);
  }

  void _goHomeTab() => setState(() => _index = 0);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        if (_index != 0) {
          setState(() => _index = 0);
          return;
        }

        final now = DateTime.now();
        final withinInterval = _lastBackPress != null &&
            now.difference(_lastBackPress!) <= const Duration(seconds: 2);

        if (withinInterval) {
          SystemNavigator.pop();
          return;
        }

        _lastBackPress = now;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Appuie de nouveau sur retour pour quitter'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: IndexedStack(
          index: _index > 2 ? _index - 1 : _index,
          children: [
            HoteHomePage(onOpenReservations: _openReservations),
            HoteReservationsPage(
              key: ValueKey(
                'reservations-${_reservationsFilter ?? 'ALL'}-$_reservationsRequest',
              ),
              onBackToHome: _goHomeTab,
              initialFilter: _reservationsFilter,
            ),
            HoteWalletPage(onBackToHome: _goHomeTab),
            HoteProfileMenuPage(
              wrapBackHandler: false,
              onOpenReservations: _openReservations,
              onOpenWallet: () => _onTap(3),
            ),
          ],
        ),
        bottomNavigationBar: HoteBottomNavBar(
          currentIndex: _index,
          onTap: _onTap,
        ),
      ),
    );
  }
}
