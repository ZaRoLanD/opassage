import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/hote/presentation/pages/hote_home_page.dart';
import 'package:opassage/features/hote/presentation/pages/hote_reservations_page.dart';
import 'package:opassage/features/hote/presentation/pages/hote_wallet_page.dart';
import 'package:opassage/features/hote/presentation/widgets/hote_bottom_nav_bar.dart';

/// Coquille du côté Hôte : bottom nav persistante + onglets.
/// Le Scanner (index 2) est une page plein écran poussée par-dessus
/// (la caméra n'a pas à vivre dans un IndexedStack), et le Profil
/// (index 4) réutilise la page profil existante.
class HoteShellPage extends StatefulWidget {
  final int initialIndex;

  const HoteShellPage({super.key, this.initialIndex = 0});

  @override
  State<HoteShellPage> createState() => _HoteShellPageState();
}

class _HoteShellPageState extends State<HoteShellPage> {
  late int _index = widget.initialIndex;

  void _onTap(int index) {
    if (index == 2) {
      context.push(AppRoutes.hoteScanner);
      return;
    }
    if (index == 4) {
      context.push(AppRoutes.profile);
      return;
    }
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _index > 2 ? _index - 1 : _index,
        children: const [
          HoteHomePage(),
          HoteReservationsPage(),
          HoteWalletPage(),
        ],
      ),
      bottomNavigationBar: HoteBottomNavBar(
        currentIndex: _index,
        onTap: _onTap,
      ),
    );
  }
}
