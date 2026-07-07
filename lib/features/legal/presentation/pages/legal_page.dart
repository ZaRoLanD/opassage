import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/theme/app_theme.dart';

enum LegalSection { terms, privacy }

/// Page CGU / Politique de confidentialité, ouverte depuis la
/// mention de la page d'inscription (ou tout autre point d'entrée
/// futur). Contenu statique, à faire valider par un conseil
/// juridique avant mise en production réelle.
class LegalPage extends StatefulWidget {
  final LegalSection initialSection;

  const LegalPage({super.key, this.initialSection = LegalSection.terms});

  @override
  State<LegalPage> createState() => _LegalPageState();
}

class _LegalPageState extends State<LegalPage> {
  late LegalSection _section = widget.initialSection;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F3FB),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: OutlinedButton(
                      onPressed: () => context.pop(),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        side: const BorderSide(
                            color: AppColors.primary, width: 2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new,
                        color: AppColors.primary,
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Text(
                      'Informations légales',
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

            // ── Bascule CGU / Confidentialité ────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.primary, width: 1.2),
                ),
                child: Row(
                  children: [
                    _SegmentButton(
                      label: "CGU",
                      selected: _section == LegalSection.terms,
                      onTap: () =>
                          setState(() => _section = LegalSection.terms),
                    ),
                    _SegmentButton(
                      label: 'Confidentialité',
                      selected: _section == LegalSection.privacy,
                      onTap: () =>
                          setState(() => _section = LegalSection.privacy),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _section == LegalSection.terms
                      ? _termsSections
                      : _privacySections,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static final _termsSections = <Widget>[
    _LegalHeading("Conditions Générales d'Utilisation"),
    _LegalParagraph(
      "Dernière mise à jour : 2026. Les présentes Conditions Générales "
      "d'Utilisation (CGU) régissent l'accès et l'usage de "
      "l'application O'Passage, qui met en relation des Hôtes "
      "proposant des hébergements/espaces et des O'Passeurs souhaitant "
      "les réserver.",
    ),
    _LegalSectionTitle('1. Acceptation des conditions'),
    _LegalParagraph(
      "En créant un compte, tu reconnais avoir lu, compris et accepté "
      "les présentes CGU. Si tu n'es pas d'accord avec l'une de ces "
      "conditions, tu ne dois pas utiliser l'application.",
    ),
    _LegalSectionTitle('2. Comptes Hôte et O’Passeur'),
    _LegalParagraph(
      "Tout utilisateur choisit un statut lors de son inscription : "
      "Hôte (propose un hébergement) ou O'Passeur (réserve un "
      "hébergement). Les informations fournies doivent être exactes "
      "et à jour. Chaque compte est personnel et ne doit pas être "
      "partagé.",
    ),
    _LegalSectionTitle('3. Réservations et paiements'),
    _LegalParagraph(
      "Une réservation n'est confirmée qu'après paiement de l'acompte "
      "requis via l'un des moyens proposés dans l'application. Les "
      "tarifs affichés incluent les conditions propres à chaque "
      "formule (repos, demi-journée, court ou long séjour).",
    ),
    _LegalSectionTitle('4. Annulation et remboursement'),
    _LegalParagraph(
      "Les conditions d'annulation et de remboursement sont indiquées "
      "lors de la réservation et peuvent varier selon l'établissement "
      "et le délai avant la date prévue.",
    ),
    _LegalSectionTitle('5. Responsabilités'),
    _LegalParagraph(
      "O'Passage agit en tant qu'intermédiaire entre Hôtes et "
      "O'Passeurs. La qualité et la conformité de l'hébergement "
      "relèvent de la responsabilité de l'Hôte. O'Passage met tout en "
      "œuvre pour assurer la fiabilité de la plateforme sans garantir "
      "un fonctionnement ininterrompu.",
    ),
    _LegalSectionTitle('6. Propriété intellectuelle'),
    _LegalParagraph(
      "L'ensemble des éléments de l'application (marque, logo, "
      "interface, contenus) sont la propriété exclusive d'O'Passage "
      "et ne peuvent être reproduits sans autorisation.",
    ),
    _LegalSectionTitle('7. Modification des CGU'),
    _LegalParagraph(
      "O'Passage peut modifier les présentes CGU à tout moment. Les "
      "utilisateurs seront informés des changements importants via "
      "l'application.",
    ),
    _LegalSectionTitle('8. Contact'),
    _LegalParagraph(
      "Pour toute question relative aux présentes CGU, contacte le "
      "support depuis la section \"Nous contacter\" de l'application.",
    ),
  ];

  static final _privacySections = <Widget>[
    _LegalHeading('Politique de Confidentialité'),
    _LegalParagraph(
      "O'Passage attache une grande importance à la protection de tes "
      "données personnelles. Cette politique explique quelles données "
      "sont collectées, pourquoi, et quels sont tes droits.",
    ),
    _LegalSectionTitle('1. Données collectées'),
    _LegalParagraph(
      "Nom, prénom, email, numéro de téléphone, mot de passe (chiffré), "
      "informations de réservation et de paiement, ainsi que ta "
      "position approximative lorsque tu autorises la localisation "
      "(recherche d'établissements, ajout d'un établissement pour les "
      "Hôtes).",
    ),
    _LegalSectionTitle('2. Finalité du traitement'),
    _LegalParagraph(
      "Ces données servent à créer et sécuriser ton compte, traiter "
      "tes réservations et paiements, afficher les établissements "
      "proches de toi, et t'envoyer des notifications relatives à tes "
      "réservations.",
    ),
    _LegalSectionTitle('3. Partage des données'),
    _LegalParagraph(
      "Tes données ne sont partagées qu'avec les prestataires "
      "nécessaires au fonctionnement du service (paiement mobile "
      "money, hébergement des photos, notifications), et jamais "
      "vendues à des tiers.",
    ),
    _LegalSectionTitle('4. Conservation'),
    _LegalParagraph(
      "Tes données sont conservées le temps nécessaire à la gestion de "
      "ton compte et de tes réservations, puis archivées ou supprimées "
      "conformément aux obligations légales applicables.",
    ),
    _LegalSectionTitle('5. Tes droits'),
    _LegalParagraph(
      "Tu peux à tout moment accéder à tes données, les corriger, ou "
      "demander la suppression de ton compte depuis les paramètres du "
      "compte ou en contactant le support.",
    ),
    _LegalSectionTitle('6. Sécurité'),
    _LegalParagraph(
      "Les mots de passe sont chiffrés et les échanges avec nos "
      "serveurs sont sécurisés. L'accès aux données sensibles est "
      "restreint aux équipes qui en ont strictement besoin.",
    ),
    _LegalSectionTitle('7. Contact'),
    _LegalParagraph(
      "Pour exercer tes droits ou pour toute question sur cette "
      "politique, contacte le support depuis la section \"Nous "
      "contacter\" de l'application.",
    ),
  ];
}

class _SegmentButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.accent : AppColors.primary,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _LegalHeading extends StatelessWidget {
  final String text;
  const _LegalHeading(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 20,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _LegalSectionTitle extends StatelessWidget {
  final String text;
  const _LegalSectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _LegalParagraph extends StatelessWidget {
  final String text;
  const _LegalParagraph(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        height: 1.45,
      ),
    );
  }
}
