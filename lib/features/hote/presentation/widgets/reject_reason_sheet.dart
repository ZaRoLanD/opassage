import 'package:flutter/material.dart';
import 'package:opassage/core/theme/app_theme.dart';

const _rejectReasons = <String>[
  'Espace Occupé',
  'Client douteux avec note faible',
  'Je n\'accepte pas de client pour le moment',
  'Carton plein (Établissement plein)',
  'Autres',
];

/// Bottom sheet de motif de rejet (« Indisponible »), affiché depuis la
/// liste des réservations et depuis l'écran de détail. Retourne le
/// commentaire construit (motifs cochés + texte libre), ou `null` si
/// l'hôte a fermé le sheet sans valider.
Future<String?> showRejectReasonSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => const _RejectReasonSheetContent(),
  );
}

class _RejectReasonSheetContent extends StatefulWidget {
  const _RejectReasonSheetContent();

  @override
  State<_RejectReasonSheetContent> createState() =>
      _RejectReasonSheetContentState();
}

class _RejectReasonSheetContentState
    extends State<_RejectReasonSheetContent> {
  final Set<String> _selected = {};
  final _explanationController = TextEditingController();

  @override
  void dispose() {
    _explanationController.dispose();
    super.dispose();
  }

  void _submit() {
    final explanation = _explanationController.text.trim();
    final comment = [
      _selected.join(', '),
      if (explanation.isNotEmpty) explanation,
    ].join('\n');
    Navigator.of(context).pop(comment);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.greyLight,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Justification de l\'indisponibilité de l\'espace',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          ..._rejectReasons.map(
            (reason) => CheckboxListTile(
              value: _selected.contains(reason),
              onChanged: (checked) => setState(() {
                if (checked ?? false) {
                  _selected.add(reason);
                } else {
                  _selected.remove(reason);
                }
              }),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.primary,
              title: Text(
                reason,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _explanationController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Explication Optionnel',
              filled: true,
              fillColor: AppColors.greyLight.withValues(alpha: 0.4),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.accent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _selected.isEmpty ? null : _submit,
              child: const Text(
                'Valider',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
