import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';

/// Intercepte le retour matériel (bouton Android / geste iOS) sur les
/// écrans "menu" de l'app pour ramener vers l'accueil au lieu de
/// quitter l'application.
///
/// Le bouton retour visible à l'écran (flèche dans les headers) garde
/// son comportement normal (context.goBack vers le parent logique),
/// car il appelle Navigator.pop() directement — seul le retour
/// système (maybePop) est intercepté ici via PopScope.canPop=false.
class MenuBackHandler extends StatelessWidget {
  final Widget child;
  final String fallbackRoute;

  const MenuBackHandler({
    super.key,
    required this.child,
    this.fallbackRoute = AppRoutes.home,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        context.go(fallbackRoute);
      },
      child: child,
    );
  }
}
