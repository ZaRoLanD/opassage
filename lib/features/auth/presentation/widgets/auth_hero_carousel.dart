import 'dart:async';

import 'package:flutter/material.dart';
import 'package:opassage/core/theme/app_theme.dart';

/// Hero partagé par les écrans de connexion et d'inscription.
/// Chaque visuel reste synchronisé avec son accroche pendant la rotation.
class AuthHeroCarousel extends StatefulWidget {
  const AuthHeroCarousel({super.key});

  @override
  State<AuthHeroCarousel> createState() => _AuthHeroCarouselState();
}

class _AuthHeroSlide {
  final String image;
  final String text;

  const _AuthHeroSlide(this.image, this.text);
}

class _AuthHeroCarouselState extends State<AuthHeroCarousel> {
  static const _slides = [
    _AuthHeroSlide(
      'assets/images/register.jpg',
      "Profite d'offres et d'avantages\npour toi seul sur ton appli !",
    ),
    _AuthHeroSlide(
      'assets/images/image_fond.jpg',
      "Rejoins l'aventure O'Passage et fais découvrir ton hébergement à de nouveaux voyageurs.",
    ),
    _AuthHeroSlide(
      'assets/images/image_de_fond.jpg',
      "Plonge dans l'univers des belles expériences d'hébergement avec O'Passage, ton appli.",
    ),
  ];

  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!mounted) return;
      setState(() => _index = (_index + 1) % _slides.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_index];
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 700),
          layoutBuilder: (currentChild, previousChildren) {
            return Stack(
              fit: StackFit.expand,
              children: [
                ...previousChildren,
                if (currentChild != null) currentChild,
              ],
            );
          },
          child: SizedBox.expand(
            key: ValueKey(slide.image),
            child: Image.asset(
              slide.image,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              filterQuality: FilterQuality.high,
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0.0, 0.5, 1.0],
              colors: [
                Colors.black.withValues(alpha: 0.2),
                Colors.black.withValues(alpha: 0.08),
                Colors.black.withValues(alpha: 0.44),
              ],
            ),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: 28,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            child: Text(
              slide.text,
              key: ValueKey(slide.text),
              style: const TextStyle(
                color: AppColors.accent,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                height: 1.25,
                shadows: [
                  Shadow(
                    color: Colors.black38,
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
