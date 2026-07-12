# Écran détail réservation (hôte) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a reservation detail screen on the host side of the Flutter app (`opassage`), reachable by tapping a card in `hote_reservations_page.dart`, matching the provided mockup, plus a structured "reject reason" bottom sheet reused by both the list and the detail screen.

**Architecture:** The detail screen consumes a `HostReservation` object passed via go_router `extra` — no new read endpoint. Four fields it needs (`establishmentType`, `city`, `neighborhood`, `unitPrice`) don't exist yet on the backend's `ReservationSummaryResponse`, so a small, additive DTO change ships first. Shared formatting logic currently private to `hote_reservations_page.dart` is extracted to a util file so the new page can reuse it without duplication.

**Tech Stack:** Spring Boot (Java, Maven) for `opassage-backend`; Flutter + Riverpod + go_router for `opassage`.

## Global Constraints

- No new backend read endpoint — the detail screen reuses data already fetched by the host reservations list (`GET /reservations/host`).
- No backend change to how rejection comments are stored — `hostComment` stays a free-text `String`; the bottom sheet builds one comment string client-side.
- "Typologie de client" field from the mockup is dropped (no real backend equivalent); its grid slot is replaced by the reservation number.
- Cream card background color (`Color(0xFFFBF3DC)`) is local to the new page file, not added to `AppColors` (single use).
- All new/changed backend fields are additive and nullable — no migration, no breaking change to `/reservations/my` or the admin view, which use the same DTO.

---

### Task 1: Backend — extend `ReservationSummaryResponse` with establishment/pricing fields

**Files:**
- Modify: `C:\Users\ZaRo\Desktop\opassage-backend\src\main\java\opassage_backend\modules\reservations\dto\response\ReservationSummaryResponse.java`
- Modify: `C:\Users\ZaRo\Desktop\opassage-backend\src\main\java\opassage_backend\modules\reservations\service\ReservationService.java` (method `toSummaryResponse`, ~line 817)

**Interfaces:**
- Produces: `ReservationSummaryResponse` gains 4 new JSON fields — `establishmentType` (string, e.g. `"HOTEL"` / `"RESIDENCE_MEUBLEE"`), `city` (string, nullable), `neighborhood` (string, nullable), `unitPrice` (number, nullable). Flutter's `HostReservation.fromJson` (Task 2) reads these exact key names.

- [ ] **Step 1: Add the 4 fields to the DTO**

In `ReservationSummaryResponse.java`, add `import opassage_backend.core.enums.EstablishmentType;` near the existing `PricingType` import, and add the fields right after `establishmentName`:

```java
    private String establishmentName;
    private EstablishmentType establishmentType;
    private String city;
    private String neighborhood;
```

And add `unitPrice` right after `totalAmount`:

```java
    private BigDecimal totalAmount;
    private BigDecimal unitPrice;
    private BigDecimal depositAmount;
```

- [ ] **Step 2: Populate the fields in `toSummaryResponse`**

In `ReservationService.java`, in `toSummaryResponse(Reservation r, Payment latestPayment)`, change:

```java
                .establishmentName(r.getRoom()
                        .getEstablishment().getName())
```

to:

```java
                .establishmentName(r.getRoom()
                        .getEstablishment().getName())
                .establishmentType(r.getRoom()
                        .getEstablishment().getEstablishmentType())
                .city(r.getRoom().getEstablishment().getCity())
                .neighborhood(r.getRoom().getEstablishment().getNeighborhood())
```

And change:

```java
                .totalAmount(r.getTotalAmount())
                .depositAmount(r.getDepositAmount())
```

to:

```java
                .totalAmount(r.getTotalAmount())
                .unitPrice(r.getRoomPricing() != null
                        ? calculatePrice(r.getRoomPricing(), r.getCheckInAt())
                        : null)
                .depositAmount(r.getDepositAmount())
```

- [ ] **Step 3: Verify the backend compiles**

Run (from `C:\Users\ZaRo\Desktop\opassage-backend`):

```bash
./mvnw.cmd compile -q
```

Expected: no output, exit code 0 (compilation succeeds).

- [ ] **Step 4: Commit**

```bash
git add src/main/java/opassage_backend/modules/reservations/dto/response/ReservationSummaryResponse.java src/main/java/opassage_backend/modules/reservations/service/ReservationService.java
git commit -m "feat: expose establishment location/type and unit price on reservation summary"
```

---

### Task 2: Flutter — extend `HostReservation` model + unit test

**Files:**
- Modify: `C:\Users\ZaRo\opassage\lib\features\hote\domain\models\host_models.dart`
- Create: `C:\Users\ZaRo\opassage\test\host_reservation_test.dart`

**Interfaces:**
- Produces: `HostReservation` gains `double? depositAmount`, `String? establishmentType`, `String? city`, `String? neighborhood`, `double? unitPrice` — all nullable, all optional in the constructor. Tasks 3 and 6 read these fields.

- [ ] **Step 1: Write the failing test**

Create `C:\Users\ZaRo\opassage\test\host_reservation_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';

void main() {
  group('HostReservation.fromJson', () {
    test('parse les nouveaux champs établissement/tarif', () {
      final reservation = HostReservation.fromJson({
        'id': 'r1',
        'reservationNumber': 'RES-001',
        'roomName': 'Studio',
        'establishmentName': 'Résidences Palmier',
        'establishmentType': 'RESIDENCE_MEUBLEE',
        'city': 'Cocody',
        'neighborhood': 'Palmeraie',
        'opasseurName': 'Jean D.',
        'status': 'PENDING',
        'totalAmount': 55000,
        'paidAmount': 0,
        'unitPrice': 10000,
        'depositAmount': 30000,
      });

      expect(reservation.establishmentType, 'RESIDENCE_MEUBLEE');
      expect(reservation.city, 'Cocody');
      expect(reservation.neighborhood, 'Palmeraie');
      expect(reservation.unitPrice, 10000.0);
      expect(reservation.depositAmount, 30000.0);
    });

    test('les nouveaux champs sont null quand absents', () {
      final reservation = HostReservation.fromJson({
        'id': 'r2',
        'reservationNumber': 'RES-002',
        'roomName': 'Chambre',
        'establishmentName': 'Hôtel X',
        'opasseurName': 'Marie K.',
        'status': 'PENDING',
        'totalAmount': 20000,
        'paidAmount': 0,
      });

      expect(reservation.establishmentType, isNull);
      expect(reservation.city, isNull);
      expect(reservation.neighborhood, isNull);
      expect(reservation.unitPrice, isNull);
      expect(reservation.depositAmount, isNull);
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run (from `C:\Users\ZaRo\opassage`):

```bash
flutter test test/host_reservation_test.dart
```

Expected: FAIL — `establishmentType` (and the other new getters) don't exist on `HostReservation` yet (compile error).

- [ ] **Step 3: Add the fields to `HostReservation`**

In `host_models.dart`, in the `HostReservation` class, add the fields after `paidAmount`:

```dart
  final double paidAmount;
  final double? depositAmount;
```

Add them to the constructor:

```dart
    required this.totalAmount,
    required this.paidAmount,
    this.depositAmount,
```

Add the 4 establishment/pricing fields after `establishmentName`:

```dart
  final String establishmentName;
  final String? establishmentType;
  final String? city;
  final String? neighborhood;
```

with matching constructor params:

```dart
    required this.establishmentName,
    this.establishmentType,
    this.city,
    this.neighborhood,
```

Add `unitPrice` after `totalAmount`:

```dart
  final double totalAmount;
  final double? unitPrice;
```

with constructor param:

```dart
    required this.totalAmount,
    this.unitPrice,
```

Update `fromJson` to parse all 5 new fields — insert after the `establishmentName` line:

```dart
        establishmentName: json['establishmentName'] as String? ?? '—',
        establishmentType: json['establishmentType'] as String?,
        city: json['city'] as String?,
        neighborhood: json['neighborhood'] as String?,
```

and after the `totalAmount` line:

```dart
        totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
        unitPrice: (json['unitPrice'] as num?)?.toDouble(),
```

and after the `paidAmount` line:

```dart
        paidAmount: (json['paidAmount'] as num?)?.toDouble() ?? 0,
        depositAmount: (json['depositAmount'] as num?)?.toDouble(),
```

- [ ] **Step 4: Run test to verify it passes**

```bash
flutter test test/host_reservation_test.dart
```

Expected: `00:0X +2: All tests passed!`

- [ ] **Step 5: Commit**

```bash
git add lib/features/hote/domain/models/host_models.dart test/host_reservation_test.dart
git commit -m "feat: map establishment location/type, unit price and deposit on HostReservation"
```

---

### Task 3: Extract shared reservation formatting utilities

**Files:**
- Create: `C:\Users\ZaRo\opassage\lib\features\hote\presentation\utils\reservation_format.dart`
- Modify: `C:\Users\ZaRo\opassage\lib\features\hote\presentation\pages\hote_reservations_page.dart`

**Interfaces:**
- Produces: top-level in `reservation_format.dart` — `NumberFormat fcfaFormat`, `DateFormat shortDateFormat`, `DateFormat longDateFormat`, `DateFormat compactDateFormat`, `DateFormat timeFormat`, `Map<String,String> statusLabels`, `Map<String,String> pricingLabels`, `Map<String,String> establishmentTypeLabels`, `Color statusColor(String status)`, `String durationLabel(HostReservation r)`, `String periodLabel(HostReservation r)`, `String emittedAgo(DateTime? createdAt)`. Task 6 imports and uses these directly.
- Consumes: `HostReservation` from `lib/features/hote/domain/models/host_models.dart` (Task 2).

This is a behavior-preserving refactor: `hote_reservations_page.dart` must render identically before and after.

- [ ] **Step 1: Create the shared utility file**

```dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';

final fcfaFormat = NumberFormat('#,##0', 'fr_FR');
final shortDateFormat = DateFormat('d MMM', 'fr_FR');
final longDateFormat = DateFormat("'Le' d MMM yyyy", 'fr_FR');
final compactDateFormat = DateFormat('dd/MM/yyyy');
final timeFormat = DateFormat("HH'h'mm", 'fr_FR');

const statusLabels = <String, String>{
  'PENDING': 'En attente',
  'APPROVED': 'Approuvée',
  'CONFIRMED': 'Confirmée',
  'CHECKED_IN': 'En cours',
  'COMPLETED': 'Terminée',
  'CANCELLED': 'Annulée',
  'REFUNDED': 'Remboursée',
  'REJECTED': 'Rejetée',
  'EXPIRED': 'Expirée',
};

const pricingLabels = <String, String>{
  'REPOS': 'Repos / Dayuse',
  'HALF_DAY': 'Demi-journée',
  'SHORT_STAY': 'Court séjour',
  'LONG_STAY': 'Long séjour',
};

const establishmentTypeLabels = <String, String>{
  'HOTEL': 'Hôtel',
  'RESIDENCE_MEUBLEE': 'Résidence meublée',
};

/// Couleur du badge de statut (maquette).
Color statusColor(String status) => switch (status) {
      'PENDING' => AppColors.accentDark,
      'APPROVED' || 'CONFIRMED' => const Color(0xFF1B9E77),
      'CHECKED_IN' => AppColors.primary,
      'COMPLETED' => AppColors.grey,
      _ => Colors.redAccent,
    };

/// Durée lisible : nuits pour un séjour, heures pour un repos.
String durationLabel(HostReservation r) {
  final start = r.checkInAt;
  final end = r.checkOutAt;
  if (start == null || end == null) return '';
  final diff = end.difference(start);
  if (diff.inHours < 24) return '(${diff.inHours} h)';
  final days = diff.inDays;
  return '($days jour${days > 1 ? 's' : ''})';
}

/// « De {date+heure} → {date+heure} (durée) », ou '—' si dates absentes.
String periodLabel(HostReservation r) {
  if (r.checkInAt == null || r.checkOutAt == null) return '—';
  return '${shortDateFormat.format(r.checkInAt!)} ${timeFormat.format(r.checkInAt!)}'
      ' → ${shortDateFormat.format(r.checkOutAt!)} ${timeFormat.format(r.checkOutAt!)} ${durationLabel(r)}';
}

/// « Émis il y a X » de la maquette.
String emittedAgo(DateTime? createdAt) {
  if (createdAt == null) return '';
  final diff = DateTime.now().difference(createdAt);
  if (diff.inMinutes < 1) return "Émis à l'instant";
  if (diff.inMinutes < 60) return 'Émis il y a ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'Émis il y a ${diff.inHours} h';
  if (diff.inDays == 1) return 'Émis hier';
  return 'Émis il y a ${diff.inDays} jours';
}
```

- [ ] **Step 2: Update `hote_reservations_page.dart` to use the shared utils**

Remove the now-duplicated top-of-file declarations (lines 12–41 in the current file: `_fcfa`, `_date`, `_time`, `_statusLabels`, `_pricingLabels`, `_statusColor`, `_emittedAgo`, `_duration`):

```dart
final _fcfa = NumberFormat('#,##0', 'fr_FR');
final _date = DateFormat('d MMM', 'fr_FR');
final _time = DateFormat("HH'h'mm", 'fr_FR');

const _statusLabels = <String, String>{ ... };

const _pricingLabels = <String, String>{ ... };

Color _statusColor(String status) => switch (status) { ... };

String _emittedAgo(DateTime? createdAt) { ... }

String _duration(HostReservation r) { ... }
```

Replace with an import:

```dart
import 'package:opassage/features/hote/presentation/utils/reservation_format.dart';
```

placed alongside the existing `hote_providers.dart` import.

Then update every reference in the file from the private name to the shared one:
- `_fcfa` → `fcfaFormat`
- `_date` → `shortDateFormat`
- `_time` → `timeFormat`
- `_statusLabels` → `statusLabels`
- `_pricingLabels` → `pricingLabels`
- `_statusColor` → `statusColor`
- `_emittedAgo` → `emittedAgo`
- `_duration(r)` → `durationLabel(r)`

(These appear in `_ReservationCard`, e.g. lines 433–536 of the original file — `pricing = pricingLabels[r.pricingType]`, `color = statusColor(r.status)`, `_date.format(...)` → `shortDateFormat.format(...)`, etc.)

- [ ] **Step 3: Verify no regressions**

```bash
flutter analyze lib/features/hote/presentation/pages/hote_reservations_page.dart lib/features/hote/presentation/utils/reservation_format.dart
```

Expected: `No issues found!`

- [ ] **Step 4: Commit**

```bash
git add lib/features/hote/presentation/utils/reservation_format.dart lib/features/hote/presentation/pages/hote_reservations_page.dart
git commit -m "refactor: extract host reservation formatting helpers to a shared util"
```

---

### Task 4: Reject-reason bottom sheet

**Files:**
- Create: `C:\Users\ZaRo\opassage\lib\features\hote\presentation\widgets\reject_reason_sheet.dart`
- Modify: `C:\Users\ZaRo\opassage\lib\features\hote\presentation\pages\hote_reservations_page.dart` (method `_reject`)

**Interfaces:**
- Produces: `Future<String?> showRejectReasonSheet(BuildContext context)` — returns the built comment string, or `null` if the user dismissed the sheet without validating.
- Consumes: nothing beyond Flutter/Material.

- [ ] **Step 1: Create the bottom sheet widget**

```dart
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
```

- [ ] **Step 2: Wire it into `_reject` in `hote_reservations_page.dart`**

Replace the current `_reject` method (the one building an `AlertDialog` with a raw `TextField`):

```dart
  Future<void> _reject(HostReservation r) async {
    final controller = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Espace indisponible ?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${r.roomName} — ${r.reservationNumber}'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Motif (visible par le client)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Indisponible'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _run(
        r.id,
        () => ref
            .read(hoteRepositoryProvider)
            .reject(r.id, comment: controller.text.trim()),
        'Réservation rejetée.');
  }
```

with:

```dart
  Future<void> _reject(HostReservation r) async {
    final comment = await showRejectReasonSheet(context);
    if (comment == null) return;
    await _run(
        r.id,
        () => ref.read(hoteRepositoryProvider).reject(r.id, comment: comment),
        'Réservation rejetée.');
  }
```

Add the import at the top of the file:

```dart
import 'package:opassage/features/hote/presentation/widgets/reject_reason_sheet.dart';
```

- [ ] **Step 3: Verify**

```bash
flutter analyze lib/features/hote/presentation/widgets/reject_reason_sheet.dart lib/features/hote/presentation/pages/hote_reservations_page.dart
```

Expected: `No issues found!`

- [ ] **Step 4: Commit**

```bash
git add lib/features/hote/presentation/widgets/reject_reason_sheet.dart lib/features/hote/presentation/pages/hote_reservations_page.dart
git commit -m "feat: structured reject-reason bottom sheet replaces plain text prompt"
```

---

### Task 5: Routing for the detail screen

**Files:**
- Modify: `C:\Users\ZaRo\opassage\lib\core\router\app_router.dart`

**Interfaces:**
- Produces: `AppRoutes.hoteReservationDetail` (String path constant, `'/hote/reservations/detail'`). `GoRouterState.extra` on that route is a `HostReservation?`.
- Consumes: `HoteReservationDetailPage` (Task 6 — declared with a `reservation` named parameter of type `HostReservation?`).

- [ ] **Step 1: Add the route constant**

In `app_router.dart`, in the `AppRoutes` class, add next to the other `hote*` constants:

```dart
  static const hoteReservationsTab = '/hote?tab=1';
  static const hoteReservationDetail = '/hote/reservations/detail';
```

- [ ] **Step 2: Register the route**

Add the import:

```dart
import 'package:opassage/features/hote/presentation/pages/hote_reservation_detail_page.dart';
```

Add the `GoRoute`, right after the `hoteRooms` route registration:

```dart
      GoRoute(
        path: AppRoutes.hoteRooms,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const HoteRoomsPage(),
        ),
      ),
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

Add the `HostReservation` import if not already present in `app_router.dart`:

```dart
import 'package:opassage/features/hote/domain/models/host_models.dart';
```

- [ ] **Step 3: Verify**

This route references `HoteReservationDetailPage`, which doesn't exist until Task 6 — so this task will not compile standalone. Run the check after Task 6 instead (Task 6, Step 4 covers `flutter analyze` for the whole `hote` feature).

- [ ] **Step 4: Commit** (combined with Task 6's commit, since the two are interdependent — see Task 6 Step 5)

---

### Task 6: `HoteReservationDetailPage`

**Files:**
- Create: `C:\Users\ZaRo\opassage\lib\features\hote\presentation\pages\hote_reservation_detail_page.dart`

**Interfaces:**
- Consumes: `HostReservation` (Task 2), `reservation_format.dart` helpers (Task 3), `showRejectReasonSheet` (Task 4), `hoteRepositoryProvider`/`hoteReservationsProvider`/`hoteStatsProvider` (existing, `hote_providers.dart`), `ToastService.success`/`.error` (existing, `core/utils/toast_service.dart`), `ImageUrl.resolve` (existing, `core/utils/image_url.dart`), `AppRoutes` + `context.goBack` (existing, `core/router/app_router.dart`).
- Produces: `HoteReservationDetailPage({Key? key, required HostReservation? reservation})` — a `ConsumerStatefulWidget`. Consumed by Task 5's route registration.

- [ ] **Step 1: Write the page**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';
import 'package:opassage/features/hote/presentation/utils/reservation_format.dart';
import 'package:opassage/features/hote/presentation/widgets/reject_reason_sheet.dart';

const _cardBackground = Color(0xFFFBF3DC);

class HoteReservationDetailPage extends ConsumerStatefulWidget {
  final HostReservation? reservation;

  const HoteReservationDetailPage({super.key, required this.reservation});

  @override
  ConsumerState<HoteReservationDetailPage> createState() =>
      _HoteReservationDetailPageState();
}

class _HoteReservationDetailPageState
    extends ConsumerState<HoteReservationDetailPage> {
  bool _busy = false;

  Future<void> _approve(HostReservation r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmer la disponibilité ?'),
        content: Text(
          '${r.roomName} — ${r.reservationNumber}\nClient : ${r.opasseurName}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Disponible'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _run(() => ref.read(hoteRepositoryProvider).approve(r.id),
        'Réservation approuvée — le client peut payer.');
  }

  Future<void> _reject(HostReservation r) async {
    final comment = await showRejectReasonSheet(context);
    if (comment == null) return;
    await _run(
        () => ref.read(hoteRepositoryProvider).reject(r.id, comment: comment),
        'Réservation rejetée.');
  }

  Future<void> _run(Future<void> Function() action, String successMessage) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) ToastService.success(context, successMessage);
      ref.invalidate(hoteReservationsProvider);
      ref.invalidate(hoteStatsProvider);
      if (mounted) context.goBack(AppRoutes.hoteHome);
    } catch (e) {
      if (mounted) {
        ToastService.error(
            context, e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.reservation;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const _Header(),
            if (r == null)
              const Expanded(child: _NotFound())
            else
              Expanded(child: _Body(reservation: r)),
          ],
        ),
      ),
      bottomNavigationBar: r == null || !r.isPending
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: _busy
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(
                              color: AppColors.primary),
                        ),
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.accent,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              onPressed: () => _approve(r),
                              child: const Text('Disponible'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.accent,
                                foregroundColor: AppColors.primary,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              onPressed: () => _reject(r),
                              child: const Text('Indisponible'),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 20),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => context.goBack(AppRoutes.hoteHome),
            icon: const Icon(Icons.arrow_back_ios_new,
                color: AppColors.accent, size: 20),
          ),
          const Text(
            'Détails réservation',
            style: TextStyle(
              color: AppColors.accent,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.grey),
            const SizedBox(height: 12),
            const Text(
              'Réservation introuvable.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: () => context.goBack(AppRoutes.hoteHome),
              child: const Text('Retour'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  final HostReservation reservation;

  const _Body({required this.reservation});

  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final photo = ImageUrl.resolve(r.roomCoverPhotoUrl);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: photo != null
                  ? Image.network(photo, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const _PhotoFallback())
                  : const _PhotoFallback(),
            ),
          ),
          const SizedBox(height: 18),
          _InfoCard(reservation: r),
          const SizedBox(height: 16),
          _OrderCard(reservation: r),
          if (r.isPending) ...[
            const SizedBox(height: 16),
            const _PendingBanner(),
          ],
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final HostReservation reservation;

  const _InfoCard({required this.reservation});

  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final location = [r.neighborhood, r.city]
        .whereType<String>()
        .where((v) => v.isNotEmpty)
        .join(', ');
    final typeLabel = establishmentTypeLabels[r.establishmentType];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  r.establishmentName,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (location.isNotEmpty)
                Text(location,
                    style: const TextStyle(color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  typeLabel ?? '—',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (r.unitPrice != null)
                Text(
                  'Prix : ${fcfaFormat.format(r.unitPrice)} FCFA',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
            ],
          ),
          Text(r.roomName, style: const TextStyle(color: AppColors.textPrimary)),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Field(label: 'CATÉGORIE DE COMMANDE',
                        value: pricingLabels[r.pricingType] ?? '—'),
                    const SizedBox(height: 14),
                    _Field(label: 'PÉRIODE', value: periodLabel(r)),
                    const SizedBox(height: 14),
                    _Field(
                      label: 'DATE',
                      value: r.createdAt != null
                          ? longDateFormat.format(r.createdAt!)
                          : '—',
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Field(
                      label: 'MONTANT',
                      value: '${fcfaFormat.format(r.totalAmount)} Fr CFA',
                    ),
                    const SizedBox(height: 14),
                    _Field(label: 'N° RÉSERVATION', value: r.reservationNumber),
                    const SizedBox(height: 14),
                    _Field(
                      label: 'DATE DÉBUT DE COMMANDE',
                      value: r.checkInAt != null
                          ? compactDateFormat.format(r.checkInAt!)
                          : '—',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final String value;

  const _Field({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _OrderCard extends StatelessWidget {
  final HostReservation reservation;

  const _OrderCard({required this.reservation});

  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final statusTitle = r.status == 'PENDING'
        ? 'Réservation à confirmer'
        : statusLabels[r.status] ?? r.status;
    final depositLabel =
        r.paidAmount > 0 ? 'Acompte payé' : 'Acompte à payer si confirmer';
    final depositValue = r.paidAmount > 0 ? r.paidAmount : r.depositAmount;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Détails de la commande',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(statusTitle,
              style: const TextStyle(
                  color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Coût total commande'),
              Text('${fcfaFormat.format(r.totalAmount)} FCFA',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
          if (depositValue != null) ...[
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(depositLabel),
                Text('${fcfaFormat.format(depositValue)} FCFA',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PendingBanner extends StatelessWidget {
  const _PendingBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE90B2F),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info, color: AppColors.white),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              "Cet O'Passeur désire être hébergé par toi ! Nous te prions "
              "de lui accorder ce privilège s'il te plaît.",
              style: TextStyle(
                color: AppColors.white,
                fontWeight: FontWeight.w700,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoFallback extends StatelessWidget {
  const _PhotoFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.greyLight,
      child: const Icon(Icons.bed_outlined, color: AppColors.grey, size: 40),
    );
  }
}
```

- [ ] **Step 2: Wire card tap navigation from the list**

In `hote_reservations_page.dart`, in `_ReservationCard.build`, wrap the outer `Container` (the one with `padding: const EdgeInsets.all(12)`) in a `GestureDetector`:

Change:

```dart
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
```

to:

```dart
    return GestureDetector(
      onTap: () => context.push(
        AppRoutes.hoteReservationDetail,
        extra: r,
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
```

And at the end of the same `build` method, change the closing of the returned widget from:

```dart
          ),
        ],
      ),
    );
  }
}
```

to:

```dart
          ),
        ],
      ),
      ),
    );
  }
}
```

(one extra closing `)` to close the wrapping `GestureDetector(`, right before the final `);` that closes `Container(`).

Buttons inside the card (`FilledButton.icon` for Disponible/Indisponible) keep working normally: Material buttons consume their own tap before it reaches the outer `GestureDetector`.

- [ ] **Step 3: Verify HoteReservationDetailPage compiles standalone**

```bash
flutter analyze lib/features/hote/presentation/pages/hote_reservation_detail_page.dart
```

Expected: `No issues found!`

- [ ] **Step 4: Verify the whole hote feature + routing (Task 5 + Task 6 together)**

```bash
flutter analyze lib/features/hote lib/core/router/app_router.dart
```

Expected: `No issues found!`

- [ ] **Step 5: Commit Task 5 + Task 6 together**

```bash
git add lib/core/router/app_router.dart lib/features/hote/presentation/pages/hote_reservation_detail_page.dart lib/features/hote/presentation/pages/hote_reservations_page.dart
git commit -m "feat: host reservation detail screen, reachable by tapping a card"
```

---

### Task 7: Manual verification

**Files:** none (verification only)

- [ ] **Step 1: Run the full Flutter test suite**

```bash
flutter test
```

Expected: all tests pass, including the new `test/host_reservation_test.dart`.

- [ ] **Step 2: Run the full analyzer**

```bash
flutter analyze
```

Expected: `No issues found!`

- [ ] **Step 3: Run the backend build**

From `C:\Users\ZaRo\Desktop\opassage-backend`:

```bash
./mvnw.cmd compile -q
```

Expected: exit code 0, no output.

- [ ] **Step 4: Manual smoke test in the running app**

With the backend running (updated build) and the Flutter app pointed at it:
1. Log in as a host with at least one `PENDING` reservation.
2. Open "Mes réservations", confirm the list still renders exactly as before (Task 3 was a pure refactor).
3. Tap a `PENDING` card → detail screen opens, shows photo, both cream cards, red banner, Disponible/Indisponible buttons.
4. Tap "Indisponible" → bottom sheet opens, "Valider" is disabled until a reason is checked; check a reason, optionally add explanation, tap "Valider" → reservation moves to `REJECTED`, toast confirms, screen returns to the list.
5. Repeat with a different `PENDING` reservation, tap "Disponible" → confirmation dialog → reservation moves to `APPROVED`, toast confirms, screen returns to the list.
6. Tap a non-`PENDING` card (e.g. `CONFIRMED`) → detail screen opens without the red banner and without action buttons, shows a status badge instead.
