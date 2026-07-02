import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Ne quitte l'application qu'après un double appui rapide sur le
/// bouton retour (pattern standard "Appuie de nouveau pour quitter").
/// Utilisé sur l'écran d'accueil, seul point où le retour matériel
/// peut effectivement fermer l'app.
class DoubleBackToExit extends StatefulWidget {
  final Widget child;
  final String message;
  final Duration interval;

  const DoubleBackToExit({
    super.key,
    required this.child,
    this.message = 'Appuie de nouveau sur retour pour quitter',
    this.interval = const Duration(seconds: 2),
  });

  @override
  State<DoubleBackToExit> createState() => _DoubleBackToExitState();
}

class _DoubleBackToExitState extends State<DoubleBackToExit> {
  DateTime? _lastBackPress;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        final now = DateTime.now();
        final withinInterval = _lastBackPress != null &&
            now.difference(_lastBackPress!) <= widget.interval;

        if (withinInterval) {
          SystemNavigator.pop();
          return;
        }

        _lastBackPress = now;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.message),
            duration: widget.interval,
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      child: widget.child,
    );
  }
}
