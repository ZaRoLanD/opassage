import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/reviews/presentation/providers/review_providers.dart';

typedef HostGuestReviewDraft = ({int rating, String comment});

Future<HostGuestReviewDraft?> showHostGuestReviewSheet(
  BuildContext context, {
  required String clientName,
}) =>
    showModalBottomSheet<HostGuestReviewDraft>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _HostGuestReviewSheet(clientName: clientName),
    );

class _HostGuestReviewSheet extends ConsumerStatefulWidget {
  final String clientName;

  const _HostGuestReviewSheet({required this.clientName});

  @override
  ConsumerState<_HostGuestReviewSheet> createState() =>
      _HostGuestReviewSheetState();
}

class _HostGuestReviewSheetState extends ConsumerState<_HostGuestReviewSheet> {
  final _commentController = TextEditingController();
  int _rating = 0;
  String? _selectedSuggestion;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canSubmit = _rating > 0 && _commentController.text.trim().isNotEmpty;
    final suggestions = _rating > 0
        ? ref.watch(hostGuestReviewSuggestionsProvider(_rating))
        : null;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Donner un avis sur ${widget.clientName}',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Cet avis sera visible uniquement par l’équipe O’Passage '
                'dans le backoffice.',
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var value = 1; value <= 5; value++)
                    IconButton(
                      tooltip: '$value étoile${value > 1 ? 's' : ''}',
                      onPressed: () => setState(() {
                        if (_selectedSuggestion != null) {
                          _commentController.clear();
                          _selectedSuggestion = null;
                        }
                        _rating = value;
                      }),
                      icon: Icon(
                        value <= _rating ? Icons.star : Icons.star_border,
                        color: AppColors.primary,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (suggestions != null) ...[
                const Text(
                    'Choisissez une proposition ou écrivez votre propre commentaire.'),
                const SizedBox(height: 8),
                suggestions.when(
                  data: (items) => items.isEmpty
                      ? const Text('Aucune proposition pour cette note.')
                      : Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: items
                              .map((item) => ChoiceChip(
                                    label: ConstrainedBox(
                                      constraints: BoxConstraints(
                                        maxWidth:
                                            MediaQuery.sizeOf(context).width -
                                                80,
                                      ),
                                      child: Text(item.text, softWrap: true),
                                    ),
                                    selected: _selectedSuggestion == item.text,
                                    onSelected: (selected) => setState(() {
                                      _selectedSuggestion =
                                          selected ? item.text : null;
                                      _commentController.text =
                                          selected ? item.text : '';
                                    }),
                                  ))
                              .toList(),
                        ),
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, __) => const Text(
                    'Propositions indisponibles. Vous pouvez écrire votre avis librement.',
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _commentController,
                maxLines: 4,
                maxLength: 2000,
                onChanged: (text) => setState(() {
                  if (text != _selectedSuggestion) _selectedSuggestion = null;
                }),
                decoration: const InputDecoration(
                  labelText: 'Commentaire sur le séjour',
                  hintText: 'Décrivez votre expérience avec ce client',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                onPressed: canSubmit
                    ? () => Navigator.pop(context, (
                          rating: _rating,
                          comment: _commentController.text.trim(),
                        ))
                    : null,
                child: const Text('Envoyer l’avis'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
