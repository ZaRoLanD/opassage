import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';
import 'package:opassage/features/hote/presentation/utils/hote_error_message.dart';

class HoteAddRoomPage extends ConsumerStatefulWidget {
  final HostEstablishment? establishment;
  final bool returnAfterCreation;

  const HoteAddRoomPage({
    super.key,
    required this.establishment,
    this.returnAfterCreation = false,
  });

  @override
  ConsumerState<HoteAddRoomPage> createState() => _HoteAddRoomPageState();
}

class _HoteAddRoomPageState extends ConsumerState<HoteAddRoomPage> {
  static const _pricingTypeOrder = [
    'REPOS',
    'HALF_DAY',
    'SHORT_STAY',
    'LONG_STAY',
  ];

  final _picker = ImagePicker();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _capacity = TextEditingController(text: '2');
  final _numberOfPieces = TextEditingController();
  final _quantity = TextEditingController(text: '1');
  final Map<String, List<TextEditingController>> _weekdayPrices = {
    for (final type in _pricingTypeOrder)
      type: List.generate(4, (_) => TextEditingController()),
  };
  final Map<String, List<TextEditingController>> _weekendPrices = {
    for (final type in _pricingTypeOrder)
      type: List.generate(4, (_) => TextEditingController()),
  };
  final Map<String, List<int>> _cancellationMinutes = {
    for (final type in _pricingTypeOrder) type: List.filled(4, 15),
  };

  final List<XFile> _photos = [];
  final Map<String, bool> _booleanFeatureValues = {};
  final Map<String, Set<String>> _selectedOptionIds = {};
  final Map<String, TextEditingController> _customFeatureValues = {};
  int _accessBeforeMinutes = 5;
  int _step = 0;
  int _reposHourCount = 4;
  int _longStayNightCount = 1;
  final Set<String> _pricingTypes = {'REPOS'};
  String? _selectedEstablishmentId;
  bool _isExpress = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedEstablishmentId = widget.establishment?.id;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _capacity.dispose();
    _numberOfPieces.dispose();
    _quantity.dispose();
    for (final controllers in _weekdayPrices.values) {
      for (final controller in controllers) {
        controller.dispose();
      }
    }
    for (final controllers in _weekendPrices.values) {
      for (final controller in controllers) {
        controller.dispose();
      }
    }
    for (final controller in _customFeatureValues.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final establishments = ref.watch(hoteEstablishmentsProvider);
    final establishmentOptions = _establishmentOptions(establishments);
    final establishment = _selectedEstablishment(establishmentOptions);
    final roomFeatures = ref.watch(roomFeaturesProvider);
    final featureCategories = _groupFeatureCategories(
      roomFeatures.valueOrNull ?? const [],
    );
    final totalSteps = 1 + featureCategories.length;
    final currentStep = _step >= totalSteps ? totalSteps - 1 : _step;
    final isLastStep = currentStep == totalSteps - 1;
    final title = currentStep == 0
        ? "Finalisation de l'enregistrement"
        : featureCategories[currentStep - 1].name;

    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            _Header(
              title: title,
              subtitle: establishment?.name ?? 'Sélectionne un établissement',
              stepLabel: 'Etape ${currentStep + 1}/$totalSteps',
              onBack: _saving ? null : () => context.goBack(AppRoutes.hoteHome),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 110),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (currentStep == 0) ...[
                      _SectionTitle(
                        title: "Ajouter des photos de l'espace",
                        subtitle: 'Au moins 5 photos sur tous les angles',
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _PhotoAction(
                              icon: Icons.photo_camera_outlined,
                              label: 'Prendre de nouvelles photos',
                              onTap: _takePhoto,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _PhotoAction(
                              icon: Icons.file_upload_outlined,
                              label: 'Ajouter des photos',
                              onTap: _pickPhotos,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _PhotoStrip(photos: _photos, onRemove: _removePhoto),
                      const SizedBox(height: 22),
                      _SectionTitle(
                        title: 'Établissement',
                        subtitle: 'Choisis où cette chambre sera enregistrée',
                      ),
                      const SizedBox(height: 12),
                      _EstablishmentSelect(
                        establishments: establishments,
                        options: establishmentOptions,
                        selectedId: _selectedEstablishmentId,
                        onChanged: (id) => setState(
                          () => _selectedEstablishmentId = id,
                        ),
                        onRetry: () =>
                            ref.invalidate(hoteEstablishmentsProvider),
                        onAddEstablishment: () =>
                            context.push(AppRoutes.hoteAddEstablishment),
                      ),
                      const SizedBox(height: 24),
                      _SectionTitle(title: 'Informations de la chambre'),
                      const SizedBox(height: 12),
                      _TextInput(
                        controller: _name,
                        hint: 'Ex: Chambre premium 1',
                        label: 'Nom de la chambre',
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _TextInput(
                              controller: _capacity,
                              hint: '2',
                              label: 'Capacite',
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StepperInput(
                              controller: _quantity,
                              label: "Nombre d'hebergements",
                            ),
                          ),
                        ],
                      ),
                      if (establishment?.establishmentType ==
                          'RESIDENCE_MEUBLEE') ...[
                        const SizedBox(height: 12),
                        _TextInput(
                          controller: _numberOfPieces,
                          label: 'Nombre de pièces (facultatif)',
                          hint: 'Ex. 3',
                          keyboardType: TextInputType.number,
                        ),
                      ],
                      const SizedBox(height: 22),
                      _SectionTitle(title: 'Ajouter une description'),
                      const SizedBox(height: 12),
                      _TextInput(
                        controller: _description,
                        hint: 'un petit texte accrocheur',
                        minLines: 5,
                        maxLines: 7,
                      ),
                      const SizedBox(height: 24),
                      _SectionTitle(
                        title: 'Catégories de commande',
                        subtitle:
                            'Sélectionne tous les usages proposés par cette chambre',
                      ),
                      const SizedBox(height: 12),
                      _PricingTypeSelect(
                        values: _pricingTypes,
                        onChanged: _setPricingTypeSelected,
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: AppColors.primary,
                        title: const Text(
                          'Commande express',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text(
                          'Un opasseur Premium peut réserver et payer sans validation préalable',
                        ),
                        value: _isExpress,
                        onChanged: _saving
                            ? null
                            : (value) => setState(() => _isExpress = value),
                      ),
                      const SizedBox(height: 24),
                      _SectionTitle(title: 'Tarification'),
                      const SizedBox(height: 16),
                      for (final pricingType in _pricingTypeOrder
                          .where(_pricingTypes.contains)) ...[
                        _PricingGrid(
                          pricingType: pricingType,
                          reposHourCount: _reposHourCount,
                          longStayNightCount: _longStayNightCount,
                          weekdayPrices: _weekdayPrices[pricingType]!,
                          weekendPrices: _weekendPrices[pricingType]!,
                          cancellationMinutes:
                              _cancellationMinutes[pricingType]!,
                          onCancellationChanged: (index, value) => setState(
                            () => _cancellationMinutes[pricingType]![index] =
                                value,
                          ),
                          onAddReposHour: _addReposHour,
                          onAddLongStayNight: _addLongStayNight,
                        ),
                        const SizedBox(height: 16),
                      ],
                      const SizedBox(height: 20),
                      _SectionTitle(title: "Politique d'acces"),
                      const SizedBox(height: 12),
                      _MinutesSelect(
                        value: _accessBeforeMinutes,
                        values: const [0, 5, 10, 15, 30, 60],
                        labelBuilder: (value) => value == 0
                            ? 'Au debut de la periode'
                            : '$value minutes avant le debut de la periode',
                        onChanged: (value) => setState(
                          () => _accessBeforeMinutes = value,
                        ),
                      ),
                    ] else ...[
                      roomFeatures.when(
                        loading: () => const Padding(
                          padding: EdgeInsets.only(top: 80),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        error: (error, _) => _FeatureError(
                          message: hoteFriendlyError(
                            error,
                            fallback: 'Equipements indisponibles',
                          ),
                          onRetry: () => ref.invalidate(roomFeaturesProvider),
                        ),
                        data: (_) => _FeatureCategoryStep(
                          category: featureCategories[currentStep - 1],
                          booleanValues: _booleanFeatureValues,
                          selectedOptionIds: _selectedOptionIds,
                          customValues: _customFeatureValues,
                          onChanged: () => setState(() {}),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 16),
            child: Row(
              children: [
                if (currentStep > 0) ...[
                  SizedBox(
                    width: 54,
                    height: 54,
                    child: OutlinedButton(
                      onPressed:
                          _saving ? null : () => setState(() => _step -= 1),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Icon(Icons.chevron_left),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: ElevatedButton(
                    onPressed: _saving
                        ? null
                        : () => _handlePrimaryAction(
                              isLastStep: isLastStep,
                              featureCategoriesLoaded: roomFeatures.hasValue,
                            ),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.accent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: AppColors.accent,
                            ),
                          )
                        : Text(
                            isLastStep
                                ? "Terminer l'enregistrement"
                                : 'Continuer',
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _takePhoto() async {
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 82,
      );
      if (photo == null) return;
      setState(() => _photos.add(photo));
    } catch (_) {
      if (!mounted) return;
      ToastService.error(context, "Impossible d'ouvrir l'appareil photo.");
    }
  }

  Future<void> _pickPhotos() async {
    try {
      final photos = await _picker.pickMultiImage(imageQuality: 82);
      if (photos.isEmpty) return;
      setState(() => _photos.addAll(photos));
    } catch (_) {
      if (!mounted) return;
      ToastService.error(context, 'Selection des photos impossible.');
    }
  }

  void _removePhoto(int index) {
    setState(() => _photos.removeAt(index));
  }

  void _setPricingTypeSelected(String pricingType, bool selected) {
    setState(() {
      if (selected) {
        _pricingTypes.add(pricingType);
      } else {
        _pricingTypes.remove(pricingType);
      }
    });
  }

  void _addReposHour() {
    setState(() {
      _reposHourCount += 1;
      _ensurePricingControllers('REPOS', _reposHourCount);
    });
  }

  void _addLongStayNight() {
    setState(() {
      _longStayNightCount += 1;
      _ensurePricingControllers('LONG_STAY', _longStayNightCount);
    });
  }

  void _ensurePricingControllers(String pricingType, int count) {
    final weekdayPrices = _weekdayPrices[pricingType]!;
    final weekendPrices = _weekendPrices[pricingType]!;
    while (weekdayPrices.length < count) {
      weekdayPrices.add(TextEditingController());
      weekendPrices.add(TextEditingController());
    }
    final cancellationMinutes = _cancellationMinutes[pricingType]!;
    while (cancellationMinutes.length < count) {
      cancellationMinutes.add(15);
    }
  }

  void _handlePrimaryAction({
    required bool isLastStep,
    required bool featureCategoriesLoaded,
  }) {
    if (_step == 0 && !_validateRoomStep()) return;

    if (!isLastStep) {
      if (!featureCategoriesLoaded) {
        ToastService.info(context, 'Chargement des equipements en cours.');
        return;
      }
      setState(() => _step += 1);
      return;
    }

    _submit();
  }

  bool _validateRoomStep() {
    final name = _name.text.trim();
    final capacity = int.tryParse(_capacity.text.trim());
    final quantity = int.tryParse(_quantity.text.trim());
    final numberOfPieces = int.tryParse(_numberOfPieces.text.trim());
    final selectedEstablishment = _selectedEstablishment(
      _establishmentOptions(ref.read(hoteEstablishmentsProvider)),
    );
    final isResidence =
        selectedEstablishment?.establishmentType == 'RESIDENCE_MEUBLEE';
    final pricings = _buildPricings();

    if (_selectedEstablishmentId == null) {
      ToastService.error(context, 'Sélectionne un établissement.');
      return false;
    }
    if (name.isEmpty) {
      ToastService.error(context, 'Le nom de la chambre est obligatoire.');
      return false;
    }
    if (_photos.length < 5) {
      ToastService.error(context, 'Ajoute au moins 5 photos de la chambre.');
      return false;
    }
    if (capacity == null || capacity < 1) {
      ToastService.error(context, 'La capacite doit etre au moins 1.');
      return false;
    }
    if (quantity == null || quantity < 1) {
      ToastService.error(context, 'Le nombre doit etre au moins 1.');
      return false;
    }
    if (isResidence &&
        _numberOfPieces.text.trim().isNotEmpty &&
        (numberOfPieces == null || numberOfPieces < 1)) {
      ToastService.error(
        context,
        'Le nombre de pièces renseigné doit être au moins 1.',
      );
      return false;
    }
    if (pricings.isEmpty) {
      ToastService.error(context, 'Renseigne au moins un tarif complet.');
      return false;
    }
    return true;
  }

  Future<void> _submit() async {
    final establishmentId = _selectedEstablishmentId;
    if (establishmentId == null) {
      ToastService.error(context, 'Sélectionne un établissement.');
      return;
    }

    final name = _name.text.trim();
    final capacity = int.tryParse(_capacity.text.trim());
    final quantity = int.tryParse(_quantity.text.trim());
    final numberOfPieces = int.tryParse(_numberOfPieces.text.trim());
    final selectedEstablishment = _selectedEstablishment(
      _establishmentOptions(ref.read(hoteEstablishmentsProvider)),
    );
    final isResidence =
        selectedEstablishment?.establishmentType == 'RESIDENCE_MEUBLEE';
    final pricings = _buildPricings();

    if (name.isEmpty) {
      ToastService.error(context, 'Le nom de la chambre est obligatoire.');
      return;
    }
    if (_photos.length < 5) {
      ToastService.error(context, 'Ajoute au moins 5 photos de la chambre.');
      return;
    }
    if (capacity == null || capacity < 1) {
      ToastService.error(context, 'La capacite doit etre au moins 1.');
      return;
    }
    if (quantity == null || quantity < 1) {
      ToastService.error(context, 'Le nombre doit etre au moins 1.');
      return;
    }
    if (isResidence &&
        _numberOfPieces.text.trim().isNotEmpty &&
        (numberOfPieces == null || numberOfPieces < 1)) {
      ToastService.error(
        context,
        'Le nombre de pièces renseigné doit être au moins 1.',
      );
      return;
    }
    if (pricings.isEmpty) {
      ToastService.error(context, 'Renseigne au moins un tarif complet.');
      return;
    }

    setState(() => _saving = true);
    try {
      final room = await ref.read(hoteRepositoryProvider).createRoom(
        establishmentId,
        {
          'name': name,
          'description': _emptyToNull(_description.text),
          'capacity': capacity,
          if (isResidence && numberOfPieces != null)
            'numberOfPieces': numberOfPieces,
          'quantity': quantity,
          'isExpress': _isExpress,
          'accessBeforeMinutes': _accessBeforeMinutes,
          'cancellationBeforeMinutes':
              pricings.first['cancellationBeforeMinutes'] ?? 15,
          'pricings': pricings,
        },
      );
      final incompleteSteps = <String>[];
      try {
        await ref.read(hoteRepositoryProvider).uploadRoomPhotos(
              room.id,
              _photos.map((photo) => photo.path).toList(growable: false),
            );
      } catch (_) {
        incompleteSteps.add('photos');
      }

      final features = _buildRoomFeaturePayload();
      if (features.isNotEmpty) {
        try {
          await ref.read(hoteRepositoryProvider).updateRoomFeatures(
                room.id,
                features,
              );
        } catch (_) {
          incompleteSteps.add('équipements');
        }
      }

      ref.invalidate(hoteRoomsProvider);
      ref.invalidate(hoteRoomsPagerProvider);
      ref.invalidate(hoteEstablishmentDetailProvider(establishmentId));
      ref.invalidate(hoteEstablishmentsProvider);
      ref.invalidate(hoteEstablishmentsPagerProvider);
      ref.invalidate(hoteDashboardProvider);
      if (!mounted) return;
      if (incompleteSteps.isEmpty) {
        ToastService.success(context, 'Chambre créée.');
      } else {
        ToastService.info(
          context,
          'Chambre créée. Enregistrement à reprendre : '
          '${incompleteSteps.join(' et ')}.',
        );
      }
      setState(() => _saving = false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (widget.returnAfterCreation) {
          context.pop(true);
        } else {
          context.go(AppRoutes.hoteRooms);
        }
      });
    } catch (error) {
      if (!mounted) return;
      ToastService.error(
        context,
        hoteFriendlyError(error, fallback: 'Creation de la chambre impossible'),
      );
    } finally {
      if (mounted && _saving) setState(() => _saving = false);
    }
  }

  List<HostEstablishment> _establishmentOptions(
    AsyncValue<List<HostEstablishment>> establishments,
  ) {
    final options = List<HostEstablishment>.of(
      establishments.valueOrNull ?? const [],
    );
    final initial = widget.establishment;
    if (initial != null && !options.any((item) => item.id == initial.id)) {
      options.insert(0, initial);
    }
    return options;
  }

  HostEstablishment? _selectedEstablishment(
    List<HostEstablishment> establishments,
  ) {
    final selectedId = _selectedEstablishmentId;
    if (selectedId == null) return null;
    for (final establishment in establishments) {
      if (establishment.id == selectedId) return establishment;
    }
    return null;
  }

  List<Map<String, dynamic>> _buildPricings() {
    final pricings = <Map<String, dynamic>>[];

    if (_pricingTypes.isEmpty) return const [];
    for (final pricingType in _pricingTypeOrder.where(_pricingTypes.contains)) {
      final categoryPricings = _buildPricingsForType(pricingType);
      if (categoryPricings.isEmpty) return const [];
      pricings.addAll(categoryPricings);
    }
    return pricings;
  }

  List<Map<String, dynamic>> _buildPricingsForType(String pricingType) {
    final pricings = <Map<String, dynamic>>[];
    final weekdayPrices = _weekdayPrices[pricingType]!;
    final weekendPrices = _weekendPrices[pricingType]!;
    final cancellationMinutes = _cancellationMinutes[pricingType]!;

    if (pricingType == 'HALF_DAY') {
      const slots = [
        {'startTime': '08:00:00', 'endTime': '14:00:00'},
        {'startTime': '14:00:00', 'endTime': '20:00:00'},
      ];
      for (var index = 0; index < slots.length; index++) {
        final weekday = _parsePrice(weekdayPrices[index].text);
        final weekend = _parsePrice(weekendPrices[index].text);
        if (weekday == null ||
            weekend == null ||
            weekday <= 0 ||
            weekend <= 0) {
          return const [];
        }
        pricings.add({
          'pricingType': 'HALF_DAY',
          'durationValue': 6,
          'startTime': slots[index]['startTime'],
          'endTime': slots[index]['endTime'],
          'weekdayPrice': weekday,
          'weekendPrice': weekend,
          'cancellationBeforeMinutes': cancellationMinutes[index],
        });
      }
      return pricings;
    }

    if (pricingType == 'SHORT_STAY') {
      final weekday = _parsePrice(weekdayPrices.first.text);
      final weekend = _parsePrice(weekendPrices.first.text);
      if (weekday == null || weekend == null || weekday <= 0 || weekend <= 0) {
        return const [];
      }
      return [
        {
          'pricingType': 'SHORT_STAY',
          'durationValue': 1,
          'weekdayPrice': weekday,
          'weekendPrice': weekend,
          'cancellationBeforeMinutes': cancellationMinutes.first,
        }
      ];
    }

    final rowCount =
        pricingType == 'LONG_STAY' ? _longStayNightCount : _reposHourCount;
    for (var index = 0; index < rowCount; index++) {
      final weekday = _parsePrice(weekdayPrices[index].text);
      final weekend = _parsePrice(weekendPrices[index].text);
      final bothEmpty = weekdayPrices[index].text.trim().isEmpty &&
          weekendPrices[index].text.trim().isEmpty;
      if (bothEmpty) continue;
      if (weekday == null || weekend == null || weekday <= 0 || weekend <= 0) {
        return const [];
      }
      pricings.add({
        'pricingType': pricingType,
        'durationValue': pricingType == 'LONG_STAY' ? index + 2 : index + 1,
        'weekdayPrice': weekday,
        'weekendPrice': weekend,
        'cancellationBeforeMinutes': cancellationMinutes[index],
      });
    }
    return pricings;
  }

  List<Map<String, dynamic>> _buildRoomFeaturePayload() {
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

  List<_RoomFeatureCategory> _groupFeatureCategories(
    List<RoomFeatureOption> features,
  ) {
    final categories = <String, _RoomFeatureCategory>{};
    for (final feature in features) {
      final key = feature.categoryId.isNotEmpty
          ? feature.categoryId
          : feature.categoryName;
      final category = categories.putIfAbsent(
        key,
        () => _RoomFeatureCategory(
          id: key,
          name: feature.categoryName,
          features: [],
        ),
      );
      category.features.add(feature);
    }
    return categories.values.toList(growable: false);
  }

  double? _parsePrice(String value) {
    final normalized = value.trim().replaceAll(' ', '').replaceAll(',', '.');
    return double.tryParse(normalized);
  }

  String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

class _Header extends StatelessWidget {
  final String title;
  final String subtitle;
  final String stepLabel;
  final VoidCallback? onBack;

  const _Header({
    required this.title,
    required this.subtitle,
    required this.stepLabel,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.primary,
      padding: EdgeInsets.fromLTRB(
        18,
        MediaQuery.paddingOf(context).top + 18,
        18,
        28,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.chevron_left),
            color: AppColors.accent,
            style: IconButton.styleFrom(
              side: const BorderSide(color: AppColors.accent),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 20,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Text(
            stepLabel,
            style: const TextStyle(
              color: AppColors.accent,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _EstablishmentSelect extends StatelessWidget {
  final AsyncValue<List<HostEstablishment>> establishments;
  final List<HostEstablishment> options;
  final String? selectedId;
  final ValueChanged<String?> onChanged;
  final VoidCallback onRetry;
  final VoidCallback onAddEstablishment;

  const _EstablishmentSelect({
    required this.establishments,
    required this.options,
    required this.selectedId,
    required this.onChanged,
    required this.onRetry,
    required this.onAddEstablishment,
  });

  @override
  Widget build(BuildContext context) {
    if (options.isNotEmpty) {
      final validSelectedId =
          options.any((item) => item.id == selectedId) ? selectedId : null;
      return DropdownButtonFormField<String>(
        key: ValueKey(validSelectedId),
        initialValue: validSelectedId,
        isExpanded: true,
        decoration: _inputDecoration(hint: 'Sélectionner un établissement'),
        icon: const Icon(
          Icons.keyboard_arrow_down_rounded,
          color: AppColors.primary,
        ),
        items: options
            .map(
              (establishment) => DropdownMenuItem<String>(
                value: establishment.id,
                child: Text(
                  establishment.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            )
            .toList(growable: false),
        onChanged: onChanged,
      );
    }

    if (establishments.isLoading) {
      return const SizedBox(
        height: 52,
        child: Center(
          child: CircularProgressIndicator(
            color: AppColors.primary,
            strokeWidth: 2.5,
          ),
        ),
      );
    }

    if (establishments.hasError) {
      return _EstablishmentSelectMessage(
        icon: Icons.cloud_off_outlined,
        message: 'Impossible de charger les établissements.',
        actionLabel: 'Réessayer',
        onAction: onRetry,
      );
    }

    return _EstablishmentSelectMessage(
      icon: Icons.home_work_outlined,
      message: "Ajoute d'abord un établissement pour créer une chambre.",
      actionLabel: 'Ajouter un établissement',
      onAction: onAddEstablishment,
    );
  }
}

class _EstablishmentSelectMessage extends StatelessWidget {
  final IconData icon;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  const _EstablishmentSelectMessage({
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),
          TextButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;

  const _SectionTitle({required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 20,
            height: 1.1,
            fontWeight: FontWeight.w900,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}

class _PhotoAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PhotoAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.58),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          height: 92,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.primary, size: 30),
              const SizedBox(height: 12),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoStrip extends StatelessWidget {
  final List<XFile> photos;
  final ValueChanged<int> onRemove;

  const _PhotoStrip({required this.photos, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 5 > photos.length ? 5 : photos.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index >= photos.length) {
            return Container(
              width: 72,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.48),
                borderRadius: BorderRadius.circular(6),
              ),
            );
          }
          return Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.file(
                  File(photos[index].path),
                  width: 72,
                  height: 92,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned(
                right: 3,
                top: 3,
                child: InkWell(
                  onTap: () => onRemove(index),
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    padding: const EdgeInsets.all(3),
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TextInput extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final String? label;
  final TextInputType? keyboardType;
  final int minLines;
  final int maxLines;

  const _TextInput({
    required this.controller,
    required this.hint,
    this.label,
    this.keyboardType,
    this.minLines = 1,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      minLines: minLines,
      maxLines: maxLines,
      inputFormatters: keyboardType == TextInputType.number
          ? [FilteringTextInputFormatter.digitsOnly]
          : null,
      decoration: _inputDecoration(hint: hint, label: label),
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _StepperInput extends StatelessWidget {
  final TextEditingController controller;
  final String label;

  const _StepperInput({required this.controller, required this.label});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: _inputDecoration(hint: 'saisir', label: label).copyWith(
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Diminuer',
              icon: const Icon(Icons.remove_circle, size: 18),
              color: AppColors.primary,
              onPressed: () {
                final value = int.tryParse(controller.text) ?? 1;
                controller.text = (value > 1 ? value - 1 : 1).toString();
              },
            ),
            IconButton(
              tooltip: 'Augmenter',
              icon: const Icon(Icons.add_circle, size: 18),
              color: AppColors.primary,
              onPressed: () {
                final value = int.tryParse(controller.text) ?? 1;
                controller.text = (value + 1).toString();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PricingTypeSelect extends StatelessWidget {
  final Set<String> values;
  final void Function(String pricingType, bool selected) onChanged;

  const _PricingTypeSelect({
    required this.values,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    const options = [
      ('REPOS', 'Repos/Dayuse', 'Tarif par heure'),
      ('HALF_DAY', 'Demi-journée', 'Créneaux 8H-14H / 14H-20H'),
      ('SHORT_STAY', 'Court séjour', 'Tarif pour une nuit'),
      ('LONG_STAY', 'Long séjour', 'Tarifs pour plusieurs nuits'),
    ];

    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0xFFE5E0EA)),
      ),
      child: Column(
        children: [
          for (var index = 0; index < options.length; index++) ...[
            CheckboxListTile(
              key: ValueKey('pricing-type-${options[index].$1}'),
              value: values.contains(options[index].$1),
              onChanged: (selected) =>
                  onChanged(options[index].$1, selected ?? false),
              activeColor: AppColors.primary,
              checkColor: AppColors.accent,
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              title: Text(
                options[index].$2,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(options[index].$3),
            ),
            if (index != options.length - 1)
              const Divider(height: 1, indent: 52),
          ],
        ],
      ),
    );
  }
}

class _PricingGrid extends StatelessWidget {
  static const _cancellationValues = [
    0,
    15,
    30,
    60,
    120,
    240,
    720,
    1440,
    2880,
    10080,
  ];

  final String pricingType;
  final int reposHourCount;
  final int longStayNightCount;
  final List<TextEditingController> weekdayPrices;
  final List<TextEditingController> weekendPrices;
  final List<int> cancellationMinutes;
  final void Function(int index, int value) onCancellationChanged;
  final VoidCallback onAddReposHour;
  final VoidCallback onAddLongStayNight;

  const _PricingGrid({
    required this.pricingType,
    required this.reposHourCount,
    required this.longStayNightCount,
    required this.weekdayPrices,
    required this.weekendPrices,
    required this.cancellationMinutes,
    required this.onCancellationChanged,
    required this.onAddReposHour,
    required this.onAddLongStayNight,
  });

  @override
  Widget build(BuildContext context) {
    final labels = switch (pricingType) {
      'HALF_DAY' => const ['8H-14H', '14H-20H'],
      'SHORT_STAY' => const ['1 nuit'],
      'LONG_STAY' => List.generate(
          longStayNightCount,
          (index) => '${index + 2} nuits',
        ),
      _ => List.generate(reposHourCount, (index) => '${index + 1}H'),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          switch (pricingType) {
            'REPOS' => 'Tarifs Repos/Dayuse',
            'HALF_DAY' => 'Tarifs Demi-journée',
            'SHORT_STAY' => 'Tarifs Court séjour',
            'LONG_STAY' => 'Tarifs Long séjour',
            _ => 'Tarifs',
          },
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _PricingColumn(
                title: 'En semaine',
                labels: labels,
                prices: weekdayPrices,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _PricingColumn(
                title: 'En week-end',
                labels: labels,
                prices: weekendPrices,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          "Délai limite d'annulation par tarif",
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        for (var index = 0; index < labels.length; index++) ...[
          Row(
            children: [
              SizedBox(
                width: 72,
                child: Text(
                  labels[index],
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              Expanded(
                child: _MinutesSelect(
                  value: cancellationMinutes[index],
                  values: _cancellationValues,
                  labelBuilder: _cancellationDelayLabel,
                  onChanged: (value) => onCancellationChanged(index, value),
                ),
              ),
            ],
          ),
          if (index != labels.length - 1) const SizedBox(height: 8),
        ],
        if (pricingType == 'REPOS') ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onAddReposHour,
            icon: const Icon(Icons.add_circle, size: 18),
            label: const Text('Ajouter une heure'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              textStyle: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
        if (pricingType == 'LONG_STAY') ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onAddLongStayNight,
            icon: const Icon(Icons.add_circle, size: 18),
            label: const Text('Ajouter une nuit'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              textStyle: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ],
    );
  }
}

String _cancellationDelayLabel(int minutes) {
  if (minutes <= 0) return "Jusqu'à l'heure d'arrivée";
  if (minutes % 1440 == 0) {
    final days = minutes ~/ 1440;
    return '$days jour${days > 1 ? 's' : ''} avant';
  }
  if (minutes % 60 == 0) {
    final hours = minutes ~/ 60;
    return '$hours heure${hours > 1 ? 's' : ''} avant';
  }
  return '$minutes minutes avant';
}

class _PricingColumn extends StatelessWidget {
  final String title;
  final List<String> labels;
  final List<TextEditingController> prices;

  const _PricingColumn({
    required this.title,
    required this.labels,
    required this.prices,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        for (var index = 0; index < labels.length; index++) ...[
          _PriceInput(label: labels[index], controller: prices[index]),
          if (index != labels.length - 1) const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _PriceInput extends StatelessWidget {
  final String label;
  final TextEditingController controller;

  const _PriceInput({required this.label, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.48),
        border: Border.all(color: Colors.black12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          SizedBox(
            width: label.length > 3 ? 68 : 38,
            child: Center(
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          Container(width: 1, color: Colors.black12),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                hintText: 'saisir le prix',
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(horizontal: 8),
              ),
              style: const TextStyle(fontSize: 13),
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(right: 8),
            child: Text(
              'Fcfa',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _MinutesSelect extends StatelessWidget {
  final int value;
  final List<int> values;
  final String Function(int value) labelBuilder;
  final ValueChanged<int> onChanged;

  const _MinutesSelect({
    required this.value,
    required this.values,
    required this.labelBuilder,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int>(
      initialValue: value,
      items: values
          .map(
            (item) => DropdownMenuItem<int>(
              value: item,
              child: Text(
                labelBuilder(item),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      onChanged: (item) {
        if (item != null) onChanged(item);
      },
      decoration: _inputDecoration(hint: ''),
      isExpanded: true,
    );
  }
}

class _RoomFeatureCategory {
  final String id;
  final String name;
  final List<RoomFeatureOption> features;

  const _RoomFeatureCategory({
    required this.id,
    required this.name,
    required this.features,
  });
}

class _FeatureCategoryStep extends StatelessWidget {
  final _RoomFeatureCategory category;
  final Map<String, bool> booleanValues;
  final Map<String, Set<String>> selectedOptionIds;
  final Map<String, TextEditingController> customValues;
  final VoidCallback onChanged;

  const _FeatureCategoryStep({
    required this.category,
    required this.booleanValues,
    required this.selectedOptionIds,
    required this.customValues,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (category.features.isEmpty) {
      return const _EmptyFeatureCategory();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < category.features.length; index++) ...[
          _FeatureField(
            feature: category.features[index],
            booleanValues: booleanValues,
            selectedOptionIds: selectedOptionIds,
            customValues: customValues,
            onChanged: onChanged,
          ),
          if (index != category.features.length - 1) const SizedBox(height: 26),
        ],
      ],
    );
  }
}

class _FeatureField extends StatelessWidget {
  final RoomFeatureOption feature;
  final Map<String, bool> booleanValues;
  final Map<String, Set<String>> selectedOptionIds;
  final Map<String, TextEditingController> customValues;
  final VoidCallback onChanged;

  const _FeatureField({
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
        Row(
          children: [
            Expanded(
              child: Text(
                feature.name,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 22,
                  height: 1.1,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            _FeatureStatusDot(active: _hasValue(valueType)),
          ],
        ),
        const SizedBox(height: 14),
        switch (valueType) {
          'SELECT' => _FeatureDropdown(
              feature: feature,
              selectedOptionIds: selectedOptionIds,
              onChanged: onChanged,
            ),
          'TEXT' => _FeatureCustomInput(
              feature: feature,
              customValues: customValues,
              keyboardType: TextInputType.text,
              onChanged: onChanged,
            ),
          'NUMBER' => _FeatureCustomInput(
              feature: feature,
              customValues: customValues,
              keyboardType: TextInputType.number,
              onChanged: onChanged,
            ),
          _ => _FeatureCheckbox(
              feature: feature,
              booleanValues: booleanValues,
              onChanged: onChanged,
            ),
        },
      ],
    );
  }

  bool _hasValue(String valueType) {
    return switch (valueType) {
      'SELECT' => selectedOptionIds[feature.id]?.isNotEmpty ?? false,
      'TEXT' ||
      'NUMBER' =>
        (customValues[feature.id]?.text.trim() ?? '').isNotEmpty,
      _ => booleanValues[feature.id] ?? false,
    };
  }
}

class _FeatureDropdown extends StatelessWidget {
  final RoomFeatureOption feature;
  final Map<String, Set<String>> selectedOptionIds;
  final VoidCallback onChanged;

  const _FeatureDropdown({
    required this.feature,
    required this.selectedOptionIds,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final selected = selectedOptionIds[feature.id] ?? <String>{};
    return Column(
      children: feature.options.map((option) {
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
          title: Text(
            option.value,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      }).toList(growable: false),
    );
  }
}

class _FeatureCustomInput extends StatelessWidget {
  final RoomFeatureOption feature;
  final Map<String, TextEditingController> customValues;
  final TextInputType keyboardType;
  final VoidCallback onChanged;

  const _FeatureCustomInput({
    required this.feature,
    required this.customValues,
    required this.keyboardType,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final controller = customValues.putIfAbsent(
      feature.id,
      TextEditingController.new,
    );
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      minLines: keyboardType == TextInputType.text ? 3 : 1,
      maxLines: keyboardType == TextInputType.text ? 5 : 1,
      inputFormatters: keyboardType == TextInputType.number
          ? [FilteringTextInputFormatter.digitsOnly]
          : null,
      onChanged: (_) => onChanged(),
      decoration: _inputDecoration(
        hint: keyboardType == TextInputType.number ? 'saisir' : 'Preciser',
      ),
    );
  }
}

class _FeatureCheckbox extends StatelessWidget {
  final RoomFeatureOption feature;
  final Map<String, bool> booleanValues;
  final VoidCallback onChanged;

  const _FeatureCheckbox({
    required this.feature,
    required this.booleanValues,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      value: booleanValues[feature.id] ?? false,
      onChanged: (value) {
        booleanValues[feature.id] = value ?? false;
        onChanged();
      },
      activeColor: AppColors.primary,
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      title: Text(
        feature.name,
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _FeatureStatusDot extends StatelessWidget {
  final bool active;

  const _FeatureStatusDot({required this.active});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? AppColors.primary : Colors.black12,
      ),
    );
  }
}

class _FeatureError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _FeatureError({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 60),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: AppColors.primary, size: 38),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: onRetry,
            child: const Text('Reessayer'),
          ),
        ],
      ),
    );
  }
}

class _EmptyFeatureCategory extends StatelessWidget {
  const _EmptyFeatureCategory();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 80),
      child: Center(
        child: Text(
          'Aucun equipement dans cette categorie.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

InputDecoration _inputDecoration({required String hint, String? label}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    filled: true,
    fillColor: Colors.white.withValues(alpha: 0.46),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: const BorderSide(color: Colors.black12),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: const BorderSide(color: Colors.black12),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.2),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  );
}
