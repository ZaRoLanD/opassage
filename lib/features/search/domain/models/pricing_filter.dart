import 'package:flutter/material.dart';

enum PricingFilter {
  repos(
    label: 'Repos / Dayuse',
    icon: Icons.bedtime_outlined,
    types: ['REPOS'],
  ),
  courtLong(
    label: 'Court / Long Séjour',
    icon: Icons.bed_outlined,
    types: ['SHORT_STAY', 'LONG_STAY'],
  ),
  halfDay(
    label: 'Demi Journée',
    icon: Icons.wb_twilight,
    types: ['HALF_DAY'],
  );

  final String label;
  final IconData icon;
  final List<String> types;

  const PricingFilter({
    required this.label,
    required this.icon,
    required this.types,
  });

  bool matches(String? pricingType) => types.contains(pricingType);
}
