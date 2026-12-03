import 'package:flutter/material.dart';

import 'brand_assets.g.dart';
import 'tokens.dart';

enum KhaanaButtonVariant { primary, secondary, ghost }

enum BrandLogoVariant { stacked, onLight, onDark }

class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.variant = BrandLogoVariant.stacked});

  final BrandLogoVariant variant;

  @override
  Widget build(BuildContext context) {
    if (variant == BrandLogoVariant.stacked) {
      return Image.memory(
        kKhaanaLogoDarkPng,
        height: 156,
        fit: BoxFit.contain,
        gaplessPlayback: true,
      );
    }

    final onDark = variant == BrandLogoVariant.onDark;
    final markBytes = onDark ? kKhaanaMarkDarkPng : kKhaanaMarkLightPng;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Transform.translate(
          offset: const Offset(0, -2),
          child: Image.memory(
            markBytes,
            height: onDark ? 28 : 25,
            fit: BoxFit.contain,
            gaplessPlayback: true,
          ),
        ),
        const SizedBox(width: 6),
        Text.rich(
          TextSpan(
            style: TextStyle(
              fontSize: onDark ? 22 : 20,
              height: 1.0,
              fontWeight: FontWeight.w800,
              letterSpacing: onDark ? -0.6 : -0.5,
              color: onDark ? KhaanaColors.cream : KhaanaColors.ink,
            ),
            children: const [
              TextSpan(text: 'khaana'),
              TextSpan(text: 'Go', style: TextStyle(color: KhaanaColors.brand)),
            ],
          ),
        ),
      ],
    );
  }
}

class BrandAppBarTitle extends StatelessWidget {
  const BrandAppBarTitle({super.key, required this.title, this.onLongPress});

  final String title;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: onLongPress,
      child: Row(children: [
        const BrandLogo(variant: BrandLogoVariant.onLight),
        const SizedBox(width: KhaanaSpace.s2),
        Flexible(child: Text(title, overflow: TextOverflow.ellipsis)),
      ]),
    );
  }
}

class OrderProgressStep {
  const OrderProgressStep({required this.step, required this.total, required this.label});

  final int step;
  final int total;
  final String label;

  double get fraction => total <= 0 ? 0 : (step / total).clamp(0.0, 1.0);
}

OrderProgressStep? orderProgressFor(String screenId, {bool hasOrder = false}) {
  const total = 9;
  return switch (screenId) {
    'E3-US1-UI1' || 'E3-US1-UI4' => const OrderProgressStep(step: 0, total: total, label: 'Choose a kitchen'),
    'E3-US1-UI2' => const OrderProgressStep(step: 1, total: total, label: 'Menu'),
    'E3-US1-UI3' => const OrderProgressStep(step: 2, total: total, label: 'Item'),
    'E4-US1-UI1' || 'E4-US2-UI1' => const OrderProgressStep(step: 3, total: total, label: 'Customize'),
    'E3-US2-UI1' => const OrderProgressStep(step: 4, total: total, label: 'Cart'),
    'E14-US2-UI1' => const OrderProgressStep(step: 5, total: total, label: 'Delivery'),
    'E5-US3-UI1' => const OrderProgressStep(step: 6, total: total, label: 'Time slot'),
    'E3-US3-UI1' || 'E3-US3-UI2' || 'E10-US3-UI1' => const OrderProgressStep(step: 7, total: total, label: 'Payment'),
    'E3-US2-UI2' => const OrderProgressStep(step: 8, total: total, label: 'Review order'),
    'E3-US4-UI2' => const OrderProgressStep(step: 9, total: total, label: 'Order placed'),
    'E17-US1-UI1' => hasOrder
        ? const OrderProgressStep(step: 9, total: total, label: 'Order placed')
        : const OrderProgressStep(step: 0, total: total, label: 'Start an order'),
    _ => null,
  };
}

class OrderProgressBar extends StatelessWidget {
  const OrderProgressBar({super.key, required this.progress});

  final OrderProgressStep progress;

  @override
  Widget build(BuildContext context) {
    final active = progress.step > 0;
    final complete = progress.step >= progress.total;
    final counter = complete
        ? 'Complete'
        : active
            ? 'Step ${progress.step} of ${progress.total}'
            : '0%';
    return Semantics(
      label: 'Order progress: ${progress.label}, step ${progress.step} of ${progress.total}',
      child: Container(
        key: const Key('order-progress-bar'),
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(KhaanaSpace.s4, KhaanaSpace.s2, KhaanaSpace.s4, KhaanaSpace.s3),
        decoration: const BoxDecoration(
          color: KhaanaColors.white,
          border: Border(bottom: BorderSide(color: KhaanaColors.line)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    progress.label,
                    overflow: TextOverflow.ellipsis,
                    style: KhaanaType.caption.copyWith(
                      color: active ? KhaanaColors.ink : KhaanaColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  counter,
                  style: KhaanaType.caption.copyWith(
                    color: active ? KhaanaColors.brandText : KhaanaColors.muted,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: KhaanaSpace.s2),
            Row(
              children: [
                for (var index = 0; index < progress.total; index++) ...[
                  if (index > 0) const SizedBox(width: KhaanaSpace.s1),
                  Expanded(
                    child: AnimatedContainer(
                      key: Key('order-progress-segment-$index'),
                      duration: KhaanaMotion.page,
                      curve: KhaanaMotion.ease,
                      height: 8,
                      decoration: BoxDecoration(
                        color: index < progress.step ? KhaanaColors.brand : KhaanaColors.cream,
                        borderRadius: BorderRadius.circular(KhaanaRadius.pill),
                        border: Border.all(
                          color: index < progress.step ? KhaanaColors.brand : KhaanaColors.line,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class KhaanaButton extends StatelessWidget {
  const KhaanaButton({super.key, required this.label, required this.onPressed, this.variant = KhaanaButtonVariant.primary, this.loading = false, this.tall = false});

  final String label;
  final VoidCallback? onPressed;
  final KhaanaButtonVariant variant;
  final bool loading;
  final bool tall;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final height = tall ? KhaanaType.controlRider : KhaanaType.control;
    final child = loading
        ? SizedBox(width: KhaanaSpace.s5, height: KhaanaSpace.s5, child: CircularProgressIndicator(strokeWidth: 2, color: variant == KhaanaButtonVariant.primary ? KhaanaColors.onBrand : KhaanaColors.brand))
        : Text(label);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(KhaanaRadius.button));
    final style = switch (variant) {
      KhaanaButtonVariant.primary => FilledButton.styleFrom(
          backgroundColor: KhaanaColors.brand,
          disabledBackgroundColor: KhaanaColors.surface2,
          foregroundColor: KhaanaColors.onBrand,
          disabledForegroundColor: KhaanaColors.muted,
          minimumSize: Size.fromHeight(height),
          textStyle: tall ? KhaanaType.riderButton : KhaanaType.button,
          shape: shape,
        ).copyWith(backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return KhaanaColors.surface2;
          if (states.contains(WidgetState.pressed)) return KhaanaColors.brandPress;
          return KhaanaColors.brand;
        })),
      KhaanaButtonVariant.secondary => OutlinedButton.styleFrom(
          foregroundColor: KhaanaColors.ink,
          disabledForegroundColor: KhaanaColors.muted,
          side: const BorderSide(color: KhaanaColors.ink),
          minimumSize: Size.fromHeight(height),
          textStyle: KhaanaType.button.copyWith(color: KhaanaColors.ink),
          shape: shape,
        ),
      KhaanaButtonVariant.ghost => TextButton.styleFrom(
          foregroundColor: KhaanaColors.ink,
          disabledForegroundColor: KhaanaColors.muted,
          minimumSize: Size.fromHeight(height),
          textStyle: KhaanaType.button.copyWith(color: KhaanaColors.ink),
          shape: shape,
        ),
    };
    final press = enabled ? onPressed : null;
    return switch (variant) {
      KhaanaButtonVariant.primary => FilledButton(onPressed: press, style: style, child: child),
      KhaanaButtonVariant.secondary => OutlinedButton(onPressed: press, style: style, child: child),
      KhaanaButtonVariant.ghost => TextButton(onPressed: press, style: style, child: child),
    };
  }
}

class KhaanaCard extends StatelessWidget {
  const KhaanaCard({super.key, required this.child, this.padding = KhaanaSpace.card});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: KhaanaColors.white,
      elevation: 0,
      shadowColor: KhaanaColors.charcoal,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KhaanaRadius.card),
        side: const BorderSide(color: KhaanaColors.line),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class KhaanaChip extends StatelessWidget {
  const KhaanaChip({super.key, required this.label, required this.selected, required this.onSelected});

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: KhaanaColors.brand,
      backgroundColor: KhaanaColors.cream,
      side: BorderSide(color: selected ? KhaanaColors.brand : KhaanaColors.line),
      shape: StadiumBorder(side: BorderSide(color: selected ? KhaanaColors.brand : KhaanaColors.line)),
      labelStyle: KhaanaType.caption.copyWith(color: selected ? KhaanaColors.onBrand : KhaanaColors.muted, fontWeight: FontWeight.w700),
      onSelected: onSelected,
    );
  }
}

class KhaanaStatusBadge extends StatelessWidget {
  const KhaanaStatusBadge({super.key, required this.label, this.tone = 'available'});

  final String label;
  final String tone;

  @override
  Widget build(BuildContext context) {
    final (color, tint) = switch (tone) {
      'full' => (KhaanaColors.full, KhaanaColors.fullTint),
      'limited' => (KhaanaColors.limited, KhaanaColors.limitedTint),
      'closed' => (KhaanaColors.closed, KhaanaColors.closedTint),
      'info' => (KhaanaColors.info, KhaanaColors.infoTint),
      _ => (KhaanaColors.ok, KhaanaColors.okTint),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: KhaanaSpace.s2, vertical: KhaanaSpace.s2),
      decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(KhaanaRadius.pill)),
      child: Text(label, style: KhaanaType.caption.copyWith(color: color, fontWeight: FontWeight.w800)),
    );
  }
}

class KhaanaEmptyState extends StatelessWidget {
  const KhaanaEmptyState({super.key, required this.message, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(KhaanaSpace.s4),
      decoration: BoxDecoration(color: KhaanaColors.cream, borderRadius: BorderRadius.circular(KhaanaRadius.card)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(message, style: KhaanaType.body.copyWith(color: KhaanaColors.muted)),
        if (action != null) ...[const SizedBox(height: KhaanaSpace.s3), action!],
      ]),
    );
  }
}

class KhaanaErrorState extends StatelessWidget {
  const KhaanaErrorState({super.key, required this.title, required this.message, required this.actionLabel, required this.onRetry});

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(title, style: KhaanaType.title),
          const SizedBox(height: KhaanaSpace.s2),
          Text(message, textAlign: TextAlign.center, style: KhaanaType.body.copyWith(color: KhaanaColors.muted)),
          const SizedBox(height: KhaanaSpace.s4),
          KhaanaButton(label: actionLabel, onPressed: onRetry),
        ]),
      ),
    );
  }
}

class KhaanaSkeleton extends StatelessWidget {
  const KhaanaSkeleton({super.key, this.lines = 3});

  final int lines;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      for (var index = 0; index < lines; index++) ...[
        if (index > 0) const SizedBox(height: KhaanaSpace.s2),
        Container(
          height: KhaanaSpace.s4,
          width: index == lines - 1 ? 160 : double.infinity,
          decoration: BoxDecoration(color: KhaanaColors.surface2, borderRadius: BorderRadius.circular(KhaanaRadius.button)),
        ),
      ],
    ]);
  }
}

class KhaanaStep {
  const KhaanaStep({required this.label, this.time = ''});

  final String label;
  final String time;
}

class KhaanaStepper extends StatelessWidget {
  const KhaanaStepper({super.key, required this.steps, required this.current, this.finished = false, this.currentKey});

  final List<KhaanaStep> steps;
  final int current;
  final bool finished;
  final Key? currentKey;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      for (var index = 0; index < steps.length; index++)
        _KhaanaStepRow(
          label: steps[index].label,
          time: steps[index].time,
          highlighted: index == current,
          done: index < current || finished,
          last: index == steps.length - 1,
          labelKey: index == current ? currentKey : null,
        ),
    ]);
  }
}

class _KhaanaStepRow extends StatelessWidget {
  const _KhaanaStepRow({required this.label, required this.time, required this.highlighted, required this.done, required this.last, this.labelKey});

  final String label;
  final String time;
  final bool highlighted;
  final bool done;
  final bool last;
  final Key? labelKey;

  @override
  Widget build(BuildContext context) {
    final color = done ? KhaanaColors.ok : highlighted ? KhaanaColors.info : KhaanaColors.muted;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
        width: KhaanaSpace.s4,
        child: Column(children: [
          Container(
            width: KhaanaSpace.s4,
            height: KhaanaSpace.s4,
            decoration: BoxDecoration(
              color: done || highlighted ? color : KhaanaColors.white,
              shape: BoxShape.circle,
              border: Border.all(color: done || highlighted ? color : KhaanaColors.line, width: 2),
            ),
          ),
          if (!last) Container(width: 2, height: KhaanaSpace.s6, color: done ? KhaanaColors.ok : KhaanaColors.line),
        ]),
      ),
      const SizedBox(width: KhaanaSpace.s4),
      Expanded(
        child: Padding(
          padding: EdgeInsets.only(bottom: last ? 0 : KhaanaSpace.s4),
          child: Row(children: [
            Expanded(
              child: Text(
                label,
                key: labelKey,
                style: KhaanaType.body.copyWith(fontWeight: highlighted ? FontWeight.w800 : FontWeight.w600, color: color),
              ),
            ),
            if (time.isNotEmpty) Text(time, style: KhaanaType.caption),
          ]),
        ),
      ),
    ]);
  }
}
