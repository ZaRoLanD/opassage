import 'package:flutter/material.dart';
import 'package:opassage/core/router/app_router.dart';

/// Intercepte le retour matériel (bouton Android / geste iOS) sur les
/// écrans de détail/sous-menu pour reproduire exactement le
/// comportement de la flèche visible à l'écran : retour au parent
/// logique (context.goBack), pas un saut direct vers l'accueil.
///
/// À utiliser sur les pages atteintes depuis un écran "menu" de
/// premier niveau (ex: détail d'une commande depuis Mes commandes,
/// Codes promo depuis Profil, etc.) — contrairement à MenuBackHandler
/// qui ramène toujours à l'accueil et s'applique aux écrans de
/// premier niveau eux-mêmes.
class DetailBackHandler extends StatelessWidget {
  final String fallbackRoute;
  final Widget child;

  const DetailBackHandler({
    super.key,
    required this.fallbackRoute,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        context.goBack(fallbackRoute);
      },
      child: child,
    );
  }
}
