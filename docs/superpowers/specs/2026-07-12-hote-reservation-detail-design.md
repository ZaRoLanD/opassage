# Écran détail réservation (côté hôte) — Design

**Date**: 2026-07-12
**Repos concernés**: `opassage` (Flutter, principal) + `opassage-backend` (Spring Boot, extension mineure du DTO)

## Contexte

Sur `hote_reservations_page.dart`, les cartes de réservation affichent déjà l'essentiel
(chambre, dates, montant, statut) avec les actions Disponible/Indisponible directement sur
la carte. Il manque un écran de détail complet, accessible en tapant sur une carte, reprenant
la maquette fournie : header violet, photo de la chambre, deux cartes crème d'informations,
bandeau d'incitation pour les demandes en attente, et actions Disponible/Indisponible.

Le rejet ("Indisponible") passe d'un simple `TextField` à un bottom sheet structuré à motifs
prédéfinis + texte libre optionnel, réutilisé à la fois sur la liste et sur le détail.

## Backend — `opassage-backend`

Fichier : `src/main/java/opassage_backend/modules/reservations/dto/response/ReservationSummaryResponse.java`

Ajouter 4 champs, tous dérivés de données déjà en base (aucune migration nécessaire) :

```java
private EstablishmentType establishmentType;
private String city;
private String neighborhood;
private BigDecimal unitPrice;
```

Fichier : `ReservationService.java`, méthode `toSummaryResponse(Reservation r, Payment latestPayment)`
— peupler ces champs :

```java
.establishmentType(r.getRoom().getEstablishment().getEstablishmentType())
.city(r.getRoom().getEstablishment().getCity())
.neighborhood(r.getRoom().getEstablishment().getNeighborhood())
.unitPrice(r.getRoomPricing() != null
        ? calculatePrice(r.getRoomPricing(), r.getCheckInAt())
        : null)
```

`calculatePrice(...)` existe déjà (ligne ~625) et retourne le tarif jour/weekend applicable —
c'est exactement le "Prix unitaire" affiché sur la maquette. Pas de nouvel endpoint : ce DTO
est déjà utilisé par `/reservations/host`, `/reservations/my` et la vue admin.

Le champ "Typologie de client" de la maquette est abandonné (aucune donnée réelle
correspondante côté opasseur).

## Frontend — `opassage`

### 1. Modèle `HostReservation` (`lib/features/hote/domain/models/host_models.dart`)

Ajouter, en gardant le parsing manuel existant (pas de codegen) :

```dart
final double? depositAmount;      // déjà exposé par le backend, pas encore mappé
final String? establishmentType;
final String? city;
final String? neighborhood;
final double? unitPrice;
```

Parsing dans `fromJson` : mêmes conventions que les champs existants (`as num?`)`.toDouble()`,
`as String?`).

### 2. Routing (`lib/core/router/app_router.dart`)

```dart
static const hoteReservationDetail = '/hote/reservations/detail';
```

`GoRoute` avec `slideTransition`, poussé par-dessus le shell (même schéma que
`hoteRooms`/`hoteAddEstablishment`). L'objet `HostReservation` est passé via `extra` — pas
de requête réseau supplémentaire, la liste a déjà tout chargé.

```dart
GoRoute(
  path: AppRoutes.hoteReservationDetail,
  pageBuilder: (context, state) => slideTransition(
    context: context,
    state: state,
    child: HoteReservationDetailPage(
      reservation: state.extra as HostReservation?,
    ),
  ),
),
```

Si `extra` est `null` (accès direct improbable, ex. deep link) : la page affiche un état
"Réservation introuvable" avec un bouton retour, pas de crash.

### 3. Nouvelle page — `lib/features/hote/presentation/pages/hote_reservation_detail_page.dart`

`ConsumerStatefulWidget` (pour gérer l'état `busy` pendant approve/reject, comme la liste).

**Structure visuelle** (fidèle à la maquette, header/couleurs repris de `hote_rooms_page.dart`) :

1. Header violet arrondi : bouton retour (`context.goBack(AppRoutes.hoteHome)`) + titre
   "Détails réservation" en gold (`AppColors.accent`).
2. Photo de la chambre en bannière (16:9 environ), `Image.network` + fallback identique à
   `_PhotoFallback` de la liste.
3. Carte crème 1 (nouvelle couleur locale, ex. `Color(0xFFFBF3DC)`, pas dans `AppColors` —
   scoping local au fichier) :
   - Ligne 1 : nom établissement (gros, violet) | localisation ("`neighborhood`, `city`")
   - Ligne 2 : type établissement (libellé humain) | "Prix : `unitPrice` FCFA"
   - Ligne 3 : nom de la chambre
   - Grille 2 colonnes :
     - Gauche : CATÉGORIE DE COMMANDE (libellé `_pricingLabels`), PÉRIODE (réutilise le
       format de `_ReservationCard` : `date+heure → date+heure (durée)`), DATE (créée le,
       format long "`Le d MMM yyyy`", = `createdAt`)
     - Droite : MONTANT (`totalAmount`), N° RÉSERVATION (`reservationNumber` — remplace
       "Typologie de client" abandonné), DATE DÉBUT DE COMMANDE (`checkInAt`, format court
       "`dd/MM/yyyy`")
4. Carte crème 2 "Détails de la commande" :
   - Titre de statut : "Réservation à confirmer" (PENDING), sinon libellé de statut existant
     (`_statusLabels`)
   - Coût total commande : `totalAmount`
   - Acompte : si PENDING/APPROVED → "Acompte à payer si confirmer" : `depositAmount` ;
     si déjà payé (`paidAmount > 0`) → "Acompte payé" : `paidAmount`
5. Bandeau rouge d'incitation — affiché **uniquement si `status == 'PENDING'`** : "Cet
   O'Passeur désire être hébergé par toi ! Nous te prions de lui accorder ce privilège
   s'il te plaît."
6. Actions, uniquement si `status == 'PENDING'` :
   - Bouton "Disponible" → réutilise `_approve` (même dialogue de confirmation que la liste)
   - Bouton "Indisponible" → ouvre le bottom sheet de rejet structuré (section suivante)
   - Sinon (statut non-PENDING) : badge de statut coloré, même logique que
     `_ReservationCard` (`_statusColor`)

Après approve/reject réussi : `ref.invalidate(hoteReservationsProvider)` +
`ref.invalidate(hoteStatsProvider)` (comme la liste), toast de succès, puis retour à la liste
(`context.goBack(AppRoutes.hoteHome)`).

### 4. Bottom sheet de rejet — nouveau widget partagé

Fichier : `lib/features/hote/presentation/widgets/reject_reason_sheet.dart`

```dart
Future<String?> showRejectReasonSheet(BuildContext context)
```

- `showModalBottomSheet` avec poignée de glissement, coins arrondis en haut, fond blanc.
- Titre "Justification de l'indisponibilité de l'espace" (violet, gras).
- 5 motifs en `CheckboxListTile` (ou équivalent stylé maison), **sélection multiple** :
  Espace Occupé, Client douteux avec note faible, Je n'accepte pas de client pour le moment,
  Carton plein (Établissement plein), Autres.
- Champ texte libre "Explication" optionnel (multiline, style grisé comme la maquette).
- Bouton "Valider" (violet, texte gold) — **désactivé tant qu'aucun motif n'est coché**.
- À la validation : construit un commentaire unique = motifs cochés joints par `", "`, puis
  `"\n" + texte libre` si non vide. Retourne cette chaîne via `Navigator.pop(ctx, comment)`.
  Si l'utilisateur ferme le sheet sans valider → retourne `null` (annulation, même
  comportement que l'`AlertDialog` actuel).

**Intégration** — remplace le contenu de `_reject()` dans `hote_reservations_page.dart` :

```dart
Future<void> _reject(HostReservation r) async {
  final comment = await showRejectReasonSheet(context);
  if (comment == null) return;
  await _run(r.id,
      () => ref.read(hoteRepositoryProvider).reject(r.id, comment: comment),
      'Réservation rejetée.');
}
```

Même appel réutilisé sur `HoteReservationDetailPage`. Aucun changement backend : le
commentaire construit est envoyé tel quel via `reject(id, comment)` existant
(`ReservationActionRequest.comment` → `hostComment`).

## Gestion d'erreurs

- `extra == null` sur la route détail → état "Réservation introuvable", pas de crash.
- Échec approve/reject → `ToastService.error` avec le message backend (même pattern que
  `_run()` existant), le bottom sheet/dialogue reste fermé (l'action a déjà été tentée).
- Photo de chambre manquante/en erreur réseau → fallback icône (`_PhotoFallback`), pas de
  crash `Image.network`.

## Hors scope

- Pas de nouvel endpoint backend de lecture (`GET /reservations/{id}`) — le détail réutilise
  les données déjà chargées par la liste.
- Pas de champ "Typologie de client" (aucune donnée réelle).
- Pas de persistance structurée des motifs de rejet côté backend (`hostComment` reste un
  texte libre) — hors scope, changerait le contrat API existant utilisé par 3 vues
  (host/my/admin).
