import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/core/widgets/app_network_image.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';
import 'package:opassage/features/hote/presentation/utils/hote_error_message.dart';

class HoteEstablishmentDetailPage extends ConsumerWidget {
  final HostEstablishment? establishment;

  const HoteEstablishmentDetailPage({super.key, this.establishment});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initial = establishment;
    if (initial == null) {
      return _MissingEstablishment(
          onBack: () => context.goBack(AppRoutes.hoteHome));
    }

    final detail = ref.watch(hoteEstablishmentDetailProvider(initial.id));
    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: detail.maybeWhen(
        data: (item) => FloatingActionButton.extended(
          onPressed: () => _showEditSheet(context, ref, item),
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.primary,
          icon: const Icon(Icons.edit_note),
          label: const Text(
            'Modifier',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
        orElse: () => null,
      ),
      body: detail.when(
        loading: () => _DetailScaffold(
          establishment: initial,
          body: const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        ),
        error: (error, _) => _DetailScaffold(
          establishment: initial,
          body: _ErrorPanel(
            message:
                hoteFriendlyError(error, fallback: 'Residence indisponible'),
            onRetry: () => ref.invalidate(
              hoteEstablishmentDetailProvider(initial.id),
            ),
          ),
        ),
        data: (item) => _DetailScaffold(
          establishment: item,
          body: _DetailContent(
            establishment: item,
            onResubmit: () => _resubmit(context, ref, item),
          ),
        ),
      ),
    );
  }

  Future<void> _showEditSheet(
    BuildContext context,
    WidgetRef ref,
    HostEstablishment establishment,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditEstablishmentSheet(establishment: establishment),
    );
  }

  Future<void> _resubmit(
    BuildContext context,
    WidgetRef ref,
    HostEstablishment establishment,
  ) async {
    try {
      await ref
          .read(hoteRepositoryProvider)
          .resubmitEstablishment(establishment.id);
      ref.invalidate(hoteEstablishmentDetailProvider(establishment.id));
      ref.invalidate(hoteEstablishmentsProvider);
      if (context.mounted) {
        ToastService.success(
          context,
          'Établissement resoumis pour validation',
        );
      }
    } catch (error) {
      if (context.mounted) {
        ToastService.error(
          context,
          hoteFriendlyError(error, fallback: 'Resoumission impossible'),
        );
      }
    }
  }
}

class _DetailScaffold extends StatelessWidget {
  final HostEstablishment establishment;
  final Widget body;

  const _DetailScaffold({
    required this.establishment,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: 220,
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.accent,
          flexibleSpace: FlexibleSpaceBar(
            title: Text(
              establishment.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            background: _HeroImage(establishment: establishment),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          sliver: SliverToBoxAdapter(child: body),
        ),
      ],
    );
  }
}

class _DetailContent extends StatelessWidget {
  final HostEstablishment establishment;
  final VoidCallback onResubmit;

  const _DetailContent({
    required this.establishment,
    required this.onResubmit,
  });

  @override
  Widget build(BuildContext context) {
    final location = [
      establishment.neighborhood,
      establishment.city,
      establishment.country,
    ].whereType<String>().where((v) => v.trim().isNotEmpty).join(', ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StatusRow(establishment: establishment),
        if (establishment.validationStatus == 'REVISION_REQUIRED') ...[
          const SizedBox(height: 14),
          _InfoCard(
            title: 'Corrections demandées',
            children: [
              Text(
                establishment.validationComment ??
                    'Notre équipe demande une mise à jour de cette fiche.',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onResubmit,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Resoumettre après correction'),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        _InfoCard(
          children: [
            _InfoLine(
                label: 'Type',
                value: _typeLabel(establishment.establishmentType)),
            _InfoLine(label: 'Localisation', value: location),
            _InfoLine(label: 'Adresse', value: establishment.address),
            if (establishment.establishmentType == 'HOTEL')
              _InfoLine(
                label: 'Nombre de chambres',
                value: establishment.totalRooms?.toString(),
              ),
            if (establishment.establishmentType == 'RESIDENCE_MEUBLEE')
              _InfoLine(
                label: 'Nombre de résidences',
                value: establishment.totalResidences?.toString(),
              ),
            _InfoLine(label: 'Telephone', value: establishment.phoneNumber),
            _InfoLine(label: 'Email', value: establishment.email),
          ],
        ),
        if ((establishment.description ?? '').trim().isNotEmpty) ...[
          const SizedBox(height: 14),
          _InfoCard(
            title: 'Description',
            children: [
              Text(
                establishment.description!,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ],
        if (establishment.features.isNotEmpty) ...[
          const SizedBox(height: 14),
          _InfoCard(
            title: 'Equipements',
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: establishment.features
                    .map((f) => Chip(
                          label: Text(f),
                          backgroundColor:
                              AppColors.primary.withValues(alpha: 0.08),
                        ))
                    .toList(),
              ),
            ],
          ),
        ],
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: () => GoRouter.of(context).push(
              AppRoutes.hoteAddRoom,
              extra: establishment,
            ),
            icon: const Icon(Icons.add_home_outlined),
            label: const Text('Ajouter une chambre'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.accent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EditEstablishmentSheet extends ConsumerStatefulWidget {
  final HostEstablishment establishment;

  const _EditEstablishmentSheet({required this.establishment});

  @override
  ConsumerState<_EditEstablishmentSheet> createState() =>
      _EditEstablishmentSheetState();
}

class _EditEstablishmentSheetState
    extends ConsumerState<_EditEstablishmentSheet> {
  late final _name = TextEditingController(text: widget.establishment.name);
  late final _city =
      TextEditingController(text: widget.establishment.city ?? '');
  late final _neighborhood =
      TextEditingController(text: widget.establishment.neighborhood ?? '');
  late final _address =
      TextEditingController(text: widget.establishment.address ?? '');
  late final _phone =
      TextEditingController(text: widget.establishment.phoneNumber ?? '');
  late final _email =
      TextEditingController(text: widget.establishment.email ?? '');
  late final _totalRooms = TextEditingController(
    text: widget.establishment.totalRooms?.toString() ?? '',
  );
  late final _totalResidences = TextEditingController(
    text: widget.establishment.totalResidences?.toString() ?? '',
  );
  late final _description =
      TextEditingController(text: widget.establishment.description ?? '');

  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _city.dispose();
    _neighborhood.dispose();
    _address.dispose();
    _phone.dispose();
    _email.dispose();
    _totalRooms.dispose();
    _totalResidences.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      ToastService.error(context, 'Le nom de la residence est obligatoire.');
      return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(hoteRepositoryProvider).updateEstablishment(
        widget.establishment.id,
        {
          'name': name,
          'city': _emptyToNull(_city.text),
          'neighborhood': _emptyToNull(_neighborhood.text),
          'address': _emptyToNull(_address.text),
          'phoneNumber': _emptyToNull(_phone.text),
          'email': _emptyToNull(_email.text),
          'description': _emptyToNull(_description.text),
          if (widget.establishment.establishmentType == 'HOTEL' &&
              int.tryParse(_totalRooms.text.trim()) != null)
            'totalRooms': int.parse(_totalRooms.text.trim()),
          if (widget.establishment.establishmentType == 'RESIDENCE_MEUBLEE' &&
              int.tryParse(_totalResidences.text.trim()) != null)
            'totalResidences': int.parse(_totalResidences.text.trim()),
        },
      );
      ref.invalidate(hoteEstablishmentsProvider);
      ref.invalidate(hoteEstablishmentsPagerProvider);
      ref.invalidate(hoteDashboardProvider);
      ref.invalidate(hoteEstablishmentDetailProvider(widget.establishment.id));
      if (!mounted) return;
      ToastService.success(context, 'Residence modifiee.');
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ToastService.error(
        context,
        hoteFriendlyError(error, fallback: 'Modification impossible'),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      maxChildSize: 0.94,
      minChildSize: 0.55,
      builder: (context, controller) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFFF9F7FF),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: ListView(
          controller: controller,
          padding: EdgeInsets.fromLTRB(
            20,
            18,
            20,
            MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          children: [
            const Text(
              'Modifier la residence',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 16),
            _EditField(controller: _name, label: 'Nom'),
            _EditField(controller: _city, label: 'Ville'),
            _EditField(controller: _neighborhood, label: 'Quartier'),
            _EditField(controller: _address, label: 'Adresse'),
            _EditField(controller: _phone, label: 'Telephone'),
            _EditField(controller: _email, label: 'Email'),
            if (widget.establishment.establishmentType == 'HOTEL')
              _EditField(
                controller: _totalRooms,
                label: 'Nombre de chambres',
                keyboardType: TextInputType.number,
              ),
            if (widget.establishment.establishmentType == 'RESIDENCE_MEUBLEE')
              _EditField(
                controller: _totalResidences,
                label: 'Nombre de résidences',
                keyboardType: TextInputType.number,
              ),
            _EditField(
              controller: _description,
              label: 'Description',
              maxLines: 4,
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.accent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _saving
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Enregistrer',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final TextInputType keyboardType;
  final int maxLines;

  const _EditField({
    required this.controller,
    required this.label,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

class _HeroImage extends StatelessWidget {
  final HostEstablishment establishment;

  const _HeroImage({required this.establishment});

  @override
  Widget build(BuildContext context) {
    final photo = ImageUrl.resolve(establishment.coverPhotoUrl);
    if (photo == null) {
      return Container(
        color: AppColors.primary,
        child: const Icon(
          Icons.apartment,
          color: AppColors.accent,
          size: 64,
        ),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        AppNetworkImage(
          imageUrl: photo,
          fallback: Container(color: AppColors.primary),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.05),
                Colors.black.withValues(alpha: 0.55),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String? title;
  final List<Widget> children;

  const _InfoCard({this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
          ],
          ...children,
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String? value;

  const _InfoLine({required this.label, this.value});

  @override
  Widget build(BuildContext context) {
    final display = (value ?? '').trim().isEmpty ? 'Non renseigne' : value!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              display,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final HostEstablishment establishment;

  const _StatusRow({required this.establishment});

  @override
  Widget build(BuildContext context) {
    final status = establishment.validationStatus;
    final color = switch (status) {
      'APPROVED' || 'VALIDATED' => const Color(0xFF2E7D32),
      'REJECTED' => const Color(0xFFE90B2F),
      'REVISION_REQUIRED' => const Color(0xFFB06A00),
      _ => AppColors.primary,
    };
    return Row(
      children: [
        Expanded(
          child: _Pill(
            icon: Icons.verified_outlined,
            label: _statusLabel(status),
            color: color,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _Pill(
            icon: establishment.isActive
                ? Icons.toggle_on_outlined
                : Icons.toggle_off_outlined,
            label: establishment.isActive ? 'Active' : 'Inactive',
            color: establishment.isActive ? AppColors.primary : AppColors.grey,
          ),
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _Pill({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorPanel({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return _InfoCard(
      children: [
        Text(
          message,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Reessayer'),
        ),
      ],
    );
  }
}

class _MissingEstablishment extends StatelessWidget {
  final VoidCallback onBack;

  const _MissingEstablishment({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.accent,
        title: const Text('Residence'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.home_work_outlined,
                color: AppColors.grey,
                size: 48,
              ),
              const SizedBox(height: 12),
              const Text(
                'Residence introuvable.',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onBack,
                child: const Text('Retour'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _typeLabel(String? type) => switch (type) {
      'HOTEL' => 'Hotel',
      'RESIDENCE_MEUBLEE' => 'Residence meublee',
      _ => type ?? 'Non renseigne',
    };

String _statusLabel(String status) => switch (status) {
      'APPROVED' || 'VALIDATED' => 'Validee',
      'REJECTED' => 'Rejetee',
      'REVISION_REQUIRED' => 'Corrections demandees',
      'PENDING' => 'En attente',
      _ => status,
    };
