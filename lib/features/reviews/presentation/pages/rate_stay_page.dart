import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/features/reviews/domain/models/review.dart';
import 'package:opassage/features/reviews/presentation/providers/review_providers.dart';

final _fcfa = NumberFormat('#,##0', 'fr_FR');
const _cardBackground = Color(0xFFFBF3DC);

class RateStayPage extends ConsumerStatefulWidget {
  final PendingReview pending;

  const RateStayPage({super.key, required this.pending});

  @override
  ConsumerState<RateStayPage> createState() => _RateStayPageState();
}

class _RateStayPageState extends ConsumerState<RateStayPage> {
  final _commentController = TextEditingController();
  int _rating = 5;
  final Set<String> _selectedTags = {};
  String? _selectedSuggestion;
  bool _hostBadges = true;
  bool _submitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String _durationLabel() {
    final value = widget.pending.durationValue ?? 1;
    switch (widget.pending.pricingType) {
      case 'REPOS':
        return '$value heure${value > 1 ? 's' : ''}';
      case 'HALF_DAY':
        return 'une demi-journée';
      case 'SHORT_STAY':
      case 'LONG_STAY':
        return '$value nuit${value > 1 ? 's' : ''}';
      default:
        return '$value';
    }
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      await ref.read(reviewRepositoryProvider).createReview(
            reservationId: widget.pending.reservationId,
            rating: _rating,
            tags: _selectedTags.toList(),
            comment: _commentController.text.trim(),
            exemplaryHost: _hostBadges,
            safeHost: _hostBadges,
          );
      ref.invalidate(pendingReviewProvider);
      if (!mounted) return;
      ToastService.success(context, 'Merci pour ton avis !');
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ToastService.error(context, "Impossible d'envoyer l'avis pour le moment");
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final suggestions = ref.watch(reviewSuggestionsProvider(_rating));
    return Scaffold(
      backgroundColor: const Color(0xFFF5F3FB),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () => context.pop(),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        side:
                            const BorderSide(color: AppColors.primary, width: 2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Icon(Icons.arrow_back_ios_new,
                          color: AppColors.primary, size: 20),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Text(
                      'Évaluer le séjour',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 30),
                children: [
                  const Text(
                    'Ton séjour doit être terminé !',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: _cardBackground,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 15,
                          height: 1.4,
                        ),
                        children: [
                          const TextSpan(text: "Merci d'avoir choisi "),
                          TextSpan(
                            text: widget.pending.establishmentName,
                            style:
                                const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const TextSpan(text: ' pour ton séjour de '),
                          TextSpan(
                            text: _durationLabel(),
                            style:
                                const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const TextSpan(text: ' à '),
                          TextSpan(
                            text:
                                '${_fcfa.format(widget.pending.totalAmount)} Fr cfa',
                            style:
                                const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Comment s’est passé ton séjour ?',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (i) {
                      final starValue = i + 1;
                      return GestureDetector(
                        onTap: () => setState(() {
                          if (_selectedSuggestion != null &&
                              _commentController.text == _selectedSuggestion) {
                            _commentController.clear();
                          }
                          _selectedSuggestion = null;
                          _rating = starValue;
                          _selectedTags.clear();
                          if (starValue <= 3) _hostBadges = false;
                        }),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(
                            starValue <= _rating
                                ? Icons.star
                                : Icons.star_border,
                            color: const Color(0xFFF5B301),
                            size: 40,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Choisis une proposition ou écris ton propre commentaire',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  suggestions.when(
                    data: (items) => items.isEmpty
                        ? const Text('Aucune proposition pour cette note.')
                        : Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: items
                                .map((item) => _TagChip(
                                      label: item.text,
                                      selected: _selectedSuggestion == item.text,
                                      onTap: () => setState(() {
                                        _selectedSuggestion = item.text;
                                        _commentController.text = item.text;
                                      }),
                                    ))
                                .toList(),
                          ),
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (_, __) => const Text(
                      'Propositions indisponibles. Tu peux écrire ton avis librement.',
                    ),
                  ),
                  if (_rating >= 4) ...[
                    const SizedBox(height: 18),
                    const Text('Points appréciés (facultatif)'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: reviewTagLabels.entries
                          .map((entry) => _TagChip(
                                label: entry.value,
                                selected: _selectedTags.contains(entry.key),
                                onTap: () => setState(() {
                                  if (!_selectedTags.remove(entry.key)) {
                                    _selectedTags.add(entry.key);
                                  }
                                }),
                              ))
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Row(
                    children: const [
                      Text(
                        'Laisse un commentaire  ',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '(Optionnel)',
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _commentController,
                    onChanged: (value) {
                      if (_selectedSuggestion != null &&
                          value != _selectedSuggestion) {
                        setState(() => _selectedSuggestion = null);
                      }
                    },
                    maxLines: 5,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppColors.white,
                      contentPadding: const EdgeInsets.all(16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: Color(0xFFF5B301)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: Color(0xFFF5B301)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    "Veux tu lui accorder les points d'hôte\nexemplaire et sûr ?",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _ChoiceButton(
                          label: 'Oui',
                          selected: _hostBadges,
                          onTap: () => setState(() => _hostBadges = true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ChoiceButton(
                          label: 'Non',
                          selected: !_hostBadges,
                          onTap: () => setState(() => _hostBadges = false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _submitting ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.accent,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: _submitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.accent,
                              ),
                            )
                          : const Text(
                              'Terminer',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TagChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: selected ? AppColors.primary : const Color(0xFFF5B301),
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.accent : AppColors.primary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ChoiceButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ChoiceButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: selected ? AppColors.primary : const Color(0xFFF5B301),
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.accent : AppColors.primary,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
