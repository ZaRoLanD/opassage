import 'package:flutter/material.dart';

class PaymentProviderLogo extends StatelessWidget {
  final String provider;
  final double width;
  final double height;
  final double borderRadius;

  const PaymentProviderLogo({
    super.key,
    required this.provider,
    this.width = 32,
    this.height = 24,
    this.borderRadius = 6,
  });

  @override
  Widget build(BuildContext context) {
    final normalizedProvider = provider.trim().toUpperCase();
    final isWave = normalizedProvider == 'WAVE';
    final assetPath = isWave
        ? 'assets/images/payment_wave.png'
        : 'assets/images/payment_djamo.jpg';

    return Semantics(
      image: true,
      label: isWave ? 'Wave' : 'Djamo',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: ColoredBox(
          color: isWave ? const Color(0xFF20C4F4) : Colors.black,
          child: SizedBox(
            width: width,
            height: height,
            child: Image.asset(
              assetPath,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              errorBuilder: (_, __, ___) => Icon(
                Icons.account_balance_wallet_outlined,
                size: height * 0.65,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
