import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';
import 'package:opassage/features/hote/presentation/utils/hote_error_message.dart';
import 'package:opassage/features/hote/presentation/widgets/hote_page_header.dart';

/// « Ajouter un espace » — assistant de création d'établissement.
/// Deux étapes : 1) infos générales, localisation GPS, équipements
/// (maquette) ; 2) photos + soumission. L'ajout des chambres se fait
/// ensuite, depuis l'écran de succès ou la gestion de l'espace.
class HoteAddEstablishmentPage extends ConsumerStatefulWidget {
  const HoteAddEstablishmentPage({super.key});

  @override
  ConsumerState<HoteAddEstablishmentPage> createState() =>
      _HoteAddEstablishmentPageState();
}

class _HoteAddEstablishmentPageState
    extends ConsumerState<HoteAddEstablishmentPage> {
  int _step = 0;

  // ── Étape 1 ──
  String _type = 'HOTEL';
  final _name = TextEditingController();
  final _city = TextEditingController();
  final _neighborhood = TextEditingController();
  final _description = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  int _totalRooms = 1;
  int _totalResidences = 1;
  double? _latitude;
  double? _longitude;
  bool _locating = false;
  final Map<String, bool> _booleanFeatureValues = {};
  final Map<String, Set<String>> _selectedOptionIds = {};
  final Map<String, TextEditingController> _customFeatureValues = {};

  // ── Étape 2 ──
  final List<XFile> _photos = [];
  bool _submitting = false;
  String? _createdId;
  HostEstablishment? _createdEstablishment;
  bool _firstRoomCreated = false;
  bool _featuresSaved = false;
  bool _photosUploaded = false;

  @override
  void dispose() {
    for (final c in [
      _name,
      _city,
      _neighborhood,
      _description,
      _address,
      _phone
    ]) {
      c.dispose();
    }
    for (final controller in _customFeatureValues.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Autorise la localisation pour utiliser le GPS.');
      }
      final position = await Geolocator.getCurrentPosition();
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
      });
      if (mounted) {
        ToastService.success(context, 'Position GPS enregistrée.');
      }
    } catch (e) {
      if (mounted) {
        ToastService.error(context,
            hoteFriendlyError(e, fallback: 'Position GPS indisponible'));
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  bool _validateStep1() {
    if (_name.text.trim().isEmpty) {
      ToastService.error(context, "Le nom de l'établissement est obligatoire.");
      return false;
    }
    if (_city.text.trim().isEmpty) {
      ToastService.error(context, 'La ville est obligatoire.');
      return false;
    }
    if (_address.text.trim().isEmpty && _latitude == null) {
      ToastService.error(context, "Saisis l'adresse ou utilise le bouton GPS.");
      return false;
    }
    return true;
  }

  Future<void> _pickPhotos() async {
    final picked = await ImagePicker().pickMultiImage(imageQuality: 85);
    if (picked.isNotEmpty) {
      setState(() => _photos.addAll(picked));
    }
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    final repo = ref.read(hoteRepositoryProvider);
    try {
      final payload = <String, dynamic>{
        'name': _name.text.trim(),
        'establishmentType': _type,
        'description':
            _description.text.trim().isEmpty ? null : _description.text.trim(),
        'phoneNumber': _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        'country': "Côte d'Ivoire",
        'city': _city.text.trim(),
        'neighborhood': _neighborhood.text.trim().isEmpty
            ? null
            : _neighborhood.text.trim(),
        'address': _address.text.trim().isEmpty
            ? '${_neighborhood.text.trim()}, ${_city.text.trim()}'
            : _address.text.trim(),
        if (_type == 'HOTEL') 'totalRooms': _totalRooms,
        if (_type == 'RESIDENCE_MEUBLEE') 'totalResidences': _totalResidences,
        'latitude': _latitude,
        'longitude': _longitude,
      };

      var id = _createdId;
      if (id == null) {
        try {
          id = await repo.createEstablishment(payload);
        } catch (error) {
          if (!_mayHaveCreatedEstablishment(error)) rethrow;

          id = await repo.findMyEstablishmentIdByName(_name.text);
          if (id == null) rethrow;
        }

        if (!mounted) return;
        setState(() => _createdId = id);
      }

      final featurePayload = _buildFeaturePayload();
      if (!_featuresSaved && featurePayload.isNotEmpty) {
        await repo.setEstablishmentFeatures(id, featurePayload);
      }
      _featuresSaved = true;

      if (!_photosUploaded && _photos.isNotEmpty) {
        try {
          await repo.uploadEstablishmentPhotos(
              id, _photos.map((p) => p.path).toList());
          _photosUploaded = true;
        } catch (error) {
          if (_isAmbiguousNetworkFailure(error)) {
            final establishment = await repo.getEstablishment(id);
            _photosUploaded = establishment.photoUrls.length >= _photos.length;
          }
          if (!_photosUploaded) rethrow;
        }
      }
      _photosUploaded = true;

      ref.invalidate(hoteEstablishmentsProvider);
      ref.invalidate(hoteEstablishmentsPagerProvider);
      ref.invalidate(hoteDashboardProvider);
      ref.invalidate(hoteRoomsProvider);
      ref.invalidate(hoteRoomsPagerProvider);
      if (!mounted) return;
      final createdEstablishmentId = id;
      setState(() {
        _createdId = createdEstablishmentId;
        _createdEstablishment = HostEstablishment(
          id: createdEstablishmentId,
          name: _name.text.trim(),
          description: _description.text.trim().isEmpty
              ? null
              : _description.text.trim(),
          establishmentType: _type,
          phoneNumber: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
          country: "Côte d'Ivoire",
          city: _city.text.trim(),
          neighborhood: _neighborhood.text.trim().isEmpty
              ? null
              : _neighborhood.text.trim(),
          address: _address.text.trim().isEmpty
              ? '${_neighborhood.text.trim()}, ${_city.text.trim()}'
              : _address.text.trim(),
          totalRooms: _type == 'HOTEL' ? _totalRooms : null,
          totalResidences:
              _type == 'RESIDENCE_MEUBLEE' ? _totalResidences : null,
          validationStatus: 'PENDING',
          isActive: true,
        );
        _step = 2;
      });
    } catch (e) {
      if (mounted) {
        final prefix = _createdId == null
            ? ''
            : 'Ton espace est cree. Reessaie pour terminer les informations. ';
        ToastService.error(
          context,
          '$prefix${hoteFriendlyError(e, fallback: 'Creation impossible')}',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _openAddRoom() async {
    final establishment = _createdEstablishment;
    if (establishment == null) {
      ToastService.error(
        context,
        "L'établissement créé est momentanément indisponible.",
      );
      return;
    }

    final roomCreated = await context.push<bool>(
      AppRoutes.hoteAddRequiredRoom,
      extra: establishment,
    );
    if (!mounted || roomCreated != true) return;

    setState(() => _firstRoomCreated = true);
  }

  void _resetForNewEstablishment() {
    setState(() {
      _step = 0;
      _type = 'HOTEL';
      for (final controller in [
        _name,
        _city,
        _neighborhood,
        _description,
        _address,
        _phone,
      ]) {
        controller.clear();
      }
      _totalRooms = 1;
      _totalResidences = 1;
      _latitude = null;
      _longitude = null;
      _booleanFeatureValues.clear();
      _selectedOptionIds.clear();
      for (final controller in _customFeatureValues.values) {
        controller.dispose();
      }
      _customFeatureValues.clear();
      _photos.clear();
      _createdId = null;
      _createdEstablishment = null;
      _firstRoomCreated = false;
      _featuresSaved = false;
      _photosUploaded = false;
    });
  }

  bool _mayHaveCreatedEstablishment(Object error) {
    if (error is! DioException) return false;
    final status = error.response?.statusCode;
    return status == 409 ||
        (status != null && status >= 500) ||
        _isAmbiguousNetworkFailure(error);
  }

  List<Map<String, dynamic>> _buildFeaturePayload() {
    final payload = <Map<String, dynamic>>[];

    for (final entry in _booleanFeatureValues.entries) {
      if (entry.value) {
        payload.add({'featureId': entry.key});
      }
    }
    for (final entry in _selectedOptionIds.entries) {
      for (final optionId in entry.value) {
        payload.add({
          'featureId': entry.key,
          'featureOptionId': optionId,
        });
      }
    }
    for (final entry in _customFeatureValues.entries) {
      final value = entry.value.text.trim();
      if (value.isNotEmpty) {
        payload.add({
          'featureId': entry.key,
          'customValue': value,
        });
      }
    }

    return payload;
  }

  bool _isAmbiguousNetworkFailure(Object error) {
    if (error is! DioException) return false;
    return error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError;
  }

  @override
  Widget build(BuildContext context) {
    // Écran de succès : plein écran, sans le header du wizard.
    if (_step == 2) {
      return PopScope(
        canPop: _firstRoomCreated,
        child: _SuccessView(
          firstRoomCreated: _firstRoomCreated,
          onFinish: () => context.goBack(AppRoutes.hoteHome),
          onAddRoom: _openAddRoom,
          onAddEstablishment: _resetForNewEstablishment,
        ),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          HotePageHeader(
            title: 'Ajouter un espace',
            onBack: () {
              if (_step > 0) {
                setState(() => _step -= 1);
              } else {
                context.goBack(AppRoutes.hoteHome);
              }
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _step == 0
                        ? "Informations générales sur l'établissement"
                        : "Photos de l'établissement",
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Text(
                  'Étape ${_step + 1}/2',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Offstage(
              child: Container(
            padding: const EdgeInsets.fromLTRB(8, 8, 16, 18),
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(28),
                bottomRight: Radius.circular(28),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          if (_step > 0) {
                            setState(() => _step -= 1);
                          } else {
                            context.goBack(AppRoutes.hoteHome);
                          }
                        },
                        icon: const Icon(Icons.arrow_back_ios_new,
                            color: AppColors.accent, size: 20),
                      ),
                      Expanded(
                        child: Text(
                          _step == 0
                              ? "Informations générales sur l'établissement"
                              : "Photos de l'établissement",
                          style: const TextStyle(
                            color: AppColors.accent,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'Étape ${_step + 1}/2',
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )),
          Expanded(
            child: _step == 0 ? _buildStep1() : _buildStep2(),
          ),
        ],
      ),
    );
  }

  // ── Étape 1 : formulaire ──

  Widget _buildStep1() {
    final features = ref.watch(establishmentFeaturesProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        _TypeToggle(
          value: _type,
          onChanged: (v) => setState(() => _type = v),
        ),
        const SizedBox(height: 18),
        const _FieldLabel("Nom de l'établissement"),
        _Input(controller: _name, hint: 'Ex les trois palmiers'),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _FieldLabel('Ville'),
                  _Input(controller: _city, hint: 'Ex Abidjan'),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _FieldLabel('Quartier'),
                  _Input(controller: _neighborhood, hint: 'Ex 7 ième Tranche'),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const _FieldLabel("Description de l'établissement"),
        _Input(
          controller: _description,
          hint: 'Petit message accrocheur',
          maxLines: 5,
        ),
        const SizedBox(height: 14),
        const _FieldLabel('Ajoutez la localisation'),
        const Text(
          "Assure-toi d'être dans les locaux pour avoir la "
          'localisation exacte',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _Input(controller: _address, hint: "Saisir l'adresse"),
            ),
            const SizedBox(width: 10),
            Material(
              color: _latitude != null ? AppColors.primary : AppColors.white,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: _locating ? null : _locate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  child: _locating
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppColors.primary),
                        )
                      : Row(
                          children: [
                            Icon(Icons.location_on,
                                size: 18,
                                color: _latitude != null
                                    ? AppColors.accent
                                    : AppColors.primary),
                            const SizedBox(width: 4),
                            Text(
                              'GPS',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: _latitude != null
                                    ? AppColors.accent
                                    : AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_type == 'HOTEL') ...[
          const _FieldLabel("Nombre de chambres dans l'établissement"),
          _RoomStepper(
            value: _totalRooms,
            onChanged: (v) => setState(() => _totalRooms = v),
          ),
        ],
        if (_type == 'RESIDENCE_MEUBLEE') ...[
          const _FieldLabel("Nombre de résidences dans l'établissement"),
          _RoomStepper(
            value: _totalResidences,
            onChanged: (v) => setState(() => _totalResidences = v),
          ),
        ],
        const SizedBox(height: 14),
        const _FieldLabel('Numéro de la réception / Établissement'),
        _Input(
          controller: _phone,
          hint: '07 07 07 07 07',
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 18),
        const _FieldLabel("Équipements généraux dans l'établissement"),
        const SizedBox(height: 6),
        features.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          ),
          error: (e, _) => Text(
            'Équipements indisponibles — tu pourras les ajouter plus tard.',
            style:
                const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          data: (list) => _FeaturesChecklist(
            features: list,
            booleanValues: _booleanFeatureValues,
            selectedOptionIds: _selectedOptionIds,
            customValues: _customFeatureValues,
            onChanged: () => setState(() {}),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 52,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.accent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () {
              if (_validateStep1()) setState(() => _step = 1);
            },
            child: const Text('Continuer',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ),
        ),
      ],
    );
  }

  // ── Étape 2 : photos + soumission ──

  Widget _buildStep2() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        const Text(
          'Ajoute des photos de ton établissement — la première sera '
          'la photo de couverture.',
          style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ..._photos.asMap().entries.map(
                  (entry) => Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          File(entry.value.path),
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 100,
                            height: 100,
                            color: AppColors.greyLight,
                            child:
                                const Icon(Icons.image, color: AppColors.grey),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 2,
                        right: 2,
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _photos.removeAt(entry.key)),
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close,
                                size: 14, color: AppColors.white),
                          ),
                        ),
                      ),
                      if (entry.key == 0)
                        Positioned(
                          left: 4,
                          bottom: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Couverture',
                              style: TextStyle(
                                color: AppColors.accent,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            Material(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: _pickPhotos,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 100,
                  height: 100,
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.add_a_photo_outlined,
                          color: AppColors.primary),
                      const SizedBox(height: 4),
                      Text(
                        _photos.isEmpty ? 'Couverture' : 'Ajouter',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        SizedBox(
          height: 52,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.accent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: AppColors.accent),
                  )
                : const Text('Soumettre mon espace',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ),
        ),
      ],
    );
  }
}

// ── Widgets du formulaire ─────────────────────────

class _TypeToggle extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _TypeToggle({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget option(String v, String label) {
      final selected = value == v;
      return Expanded(
        child: Material(
          color: selected ? AppColors.primary : AppColors.greyLight,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: () => onChanged(v),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              alignment: Alignment.center,
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                  color: selected ? AppColors.accent : AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        option('HOTEL', 'Hôtel'),
        const SizedBox(width: 8),
        option('RESIDENCE_MEUBLEE', 'Résidence meublée'),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class _Input extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final int maxLines;
  final TextInputType? keyboardType;

  const _Input({
    required this.controller,
    required this.hint,
    this.maxLines = 1,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle:
            const TextStyle(color: AppColors.grey, fontStyle: FontStyle.italic),
        filled: true,
        fillColor: AppColors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.greyLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.greyLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
      ),
    );
  }
}

class _RoomStepper extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const _RoomStepper({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 190,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.greyLight),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$value',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: value > 1 ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_circle, color: AppColors.primary),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => onChanged(value + 1),
            icon: const Icon(Icons.add_circle, color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

class _FeaturesChecklist extends StatelessWidget {
  final List<EstablishmentFeatureOption> features;
  final Map<String, bool> booleanValues;
  final Map<String, Set<String>> selectedOptionIds;
  final Map<String, TextEditingController> customValues;
  final VoidCallback onChanged;

  const _FeaturesChecklist({
    required this.features,
    required this.booleanValues,
    required this.selectedOptionIds,
    required this.customValues,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (features.isEmpty) {
      return const Text(
        'Aucun équipement configuré pour le moment.',
        style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
      );
    }

    final byCategory = <String, List<EstablishmentFeatureOption>>{};
    for (final f in features) {
      byCategory.putIfAbsent(f.categoryName, () => []).add(f);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: byCategory.entries.map((entry) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Text(
                entry.key,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            for (final feature in entry.value) ...[
              _EstablishmentFeatureField(
                feature: feature,
                booleanValues: booleanValues,
                selectedOptionIds: selectedOptionIds,
                customValues: customValues,
                onChanged: onChanged,
              ),
              const SizedBox(height: 12),
            ],
          ],
        );
      }).toList(),
    );
  }
}

class _EstablishmentFeatureField extends StatelessWidget {
  final EstablishmentFeatureOption feature;
  final Map<String, bool> booleanValues;
  final Map<String, Set<String>> selectedOptionIds;
  final Map<String, TextEditingController> customValues;
  final VoidCallback onChanged;

  const _EstablishmentFeatureField({
    required this.feature,
    required this.booleanValues,
    required this.selectedOptionIds,
    required this.customValues,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final valueType = feature.valueType.toUpperCase();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          feature.name,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        switch (valueType) {
          'SELECT' => Column(
              children: feature.options.map((option) {
                final selected = selectedOptionIds[feature.id] ?? <String>{};
                return CheckboxListTile(
                  value: selected.contains(option.id),
                  onChanged: (checked) {
                    final values = selectedOptionIds.putIfAbsent(
                      feature.id,
                      () => <String>{},
                    );
                    if (checked ?? false) {
                      values.add(option.id);
                    } else {
                      values.remove(option.id);
                      if (values.isEmpty) selectedOptionIds.remove(feature.id);
                    }
                    onChanged();
                  },
                  activeColor: AppColors.primary,
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                  title: Text(option.value),
                );
              }).toList(growable: false),
            ),
          'TEXT' || 'NUMBER' => TextField(
              controller: customValues.putIfAbsent(
                feature.id,
                TextEditingController.new,
              ),
              keyboardType: valueType == 'NUMBER'
                  ? TextInputType.number
                  : TextInputType.text,
              onChanged: (_) => onChanged(),
              decoration: _featureInputDecoration(
                valueType == 'NUMBER' ? 'Saisir une valeur' : 'Préciser',
              ),
            ),
          _ => CheckboxListTile(
              value: booleanValues[feature.id] ?? false,
              onChanged: (value) {
                booleanValues[feature.id] = value ?? false;
                onChanged();
              },
              activeColor: AppColors.primary,
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              title: const Text('Disponible'),
            ),
        },
      ],
    );
  }
}

InputDecoration _featureInputDecoration(String hint) {
  return InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: AppColors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.greyLight),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.greyLight),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.primary),
    ),
  );
}

/// Écran de succès (maquette « Super ») : badge, message, et les
/// trois actions — Terminer, ajouter un hébergement (chambre) à cet
/// établissement, ou repartir sur un autre établissement.
class _SuccessView extends StatelessWidget {
  final bool firstRoomCreated;
  final VoidCallback onFinish;
  final VoidCallback onAddRoom;
  final VoidCallback onAddEstablishment;

  const _SuccessView({
    required this.firstRoomCreated,
    required this.onFinish,
    required this.onAddRoom,
    required this.onAddEstablishment,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Column(
        children: [
          const SizedBox(height: 120),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(40),
                  topRight: Radius.circular(40),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    const SizedBox(height: 70),
                    Container(
                      width: 110,
                      height: 110,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.verified,
                        color: AppColors.accent,
                        size: 56,
                      ),
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      'Super',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      firstRoomCreated
                          ? 'Ton hébergement est enregistré avec succès'
                          : 'Ton établissement est enregistré avec succès',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      firstRoomCreated
                          ? 'Il est en attente de validation par notre équipe — '
                              'tu seras notifié dès qu\'il sera approuvé.'
                          : 'Ajoute maintenant au moins un hébergement pour '
                              'terminer la création de ton établissement.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 32),
                    if (firstRoomCreated) ...[
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.accent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: onFinish,
                          child: const Text(
                            'Terminer',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(
                            color: AppColors.primary,
                            width: 1.2,
                          ),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: onAddRoom,
                        icon: const Icon(Icons.add_circle, size: 22),
                        label: Text(
                          firstRoomCreated
                              ? 'Ajouter un autre hébergement'
                              : 'Ajouter le premier hébergement',
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    if (firstRoomCreated) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            foregroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: onAddEstablishment,
                          icon: const Icon(Icons.add_circle, size: 22),
                          label: const Text(
                            'Ajouter un autre établissement',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
