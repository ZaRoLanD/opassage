import 'package:flutter/material.dart';

/// Placeholder animé léger pour les chargements de contenu.
///
/// Il conserve la forme du contenu final afin d'éviter les sauts de mise en
/// page, contrairement à un indicateur circulaire centré.
class SkeletonBox extends StatefulWidget {
  final double? width;
  final double height;
  final BorderRadiusGeometry borderRadius;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(10)),
  });

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: Color.lerp(
            colors.surfaceContainerHighest,
            colors.surface,
            0.25 + (_controller.value * 0.5),
          ),
          borderRadius: widget.borderRadius,
        ),
      ),
    );
  }
}

class SkeletonLine extends StatelessWidget {
  final double widthFactor;
  final double height;

  const SkeletonLine({
    super.key,
    this.widthFactor = 1,
    this.height = 12,
  }) : assert(widthFactor > 0 && widthFactor <= 1);

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: Alignment.centerLeft,
      child: SkeletonBox(height: height),
    );
  }
}

class SkeletonCardList extends StatelessWidget {
  final Widget Function(BuildContext context) itemBuilder;
  final int itemCount;
  final EdgeInsetsGeometry padding;
  final double spacing;

  const SkeletonCardList({
    super.key,
    required this.itemBuilder,
    this.itemCount = 3,
    this.padding = const EdgeInsets.fromLTRB(16, 10, 16, 24),
    this.spacing = 12,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: padding,
      itemCount: itemCount,
      separatorBuilder: (_, __) => SizedBox(height: spacing),
      itemBuilder: (context, _) => itemBuilder(context),
    );
  }
}

class ReservationCardSkeleton extends StatelessWidget {
  const ReservationCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: const Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 104, height: 100),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonLine(widthFactor: 0.86, height: 17),
                    SizedBox(height: 10),
                    SkeletonLine(widthFactor: 0.62),
                    SizedBox(height: 8),
                    SkeletonLine(widthFactor: 0.78),
                    SizedBox(height: 8),
                    SkeletonLine(widthFactor: 0.5),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          Divider(height: 1),
          SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SkeletonBox(width: 105, height: 18),
              SkeletonBox(width: 92, height: 28),
            ],
          ),
        ],
      ),
    );
  }
}
