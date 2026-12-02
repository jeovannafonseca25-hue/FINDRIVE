import 'package:findrive_design_system/findrive_design_system.dart';
import 'package:flutter/material.dart';

/// Shows the result of a save at the bottom of the screen.
///
/// Messages starting with "Não" or "Falta" are treated as errors.
void showSaveFeedback(BuildContext context, String message) {
  final isError = message.startsWith('Não') || message.startsWith('Falta');
  final colors = Theme.of(context).colorScheme;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? colors.error : colors.primary,
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle,
              color: isError ? colors.onError : colors.onPrimary,
            ),
            const Gap.sm(),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: isError ? colors.onError : colors.onPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}

/// Row of selectable pills (vehicle type, category, regime...).
class ChoicePills<T> extends StatelessWidget {
  const ChoicePills({
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
    super.key,
    this.iconOf,
  });

  final List<T> options;
  final T selected;
  final String Function(T) labelOf;
  final IconData Function(T)? iconOf;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final option in options)
          ChoiceChip(
            key: ValueKey('choice_$option'),
            selected: option == selected,
            onSelected: (_) => onSelected(option),
            showCheckmark: false,
            avatar: iconOf == null
                ? null
                : Icon(
                    iconOf!(option),
                    size: 18,
                    color: option == selected
                        ? colors.onPrimary
                        : colors.onSurfaceVariant,
                  ),
            label: Text(labelOf(option)),
            labelStyle: TextStyle(
              fontWeight: FontWeight.w700,
              color: option == selected ? colors.onPrimary : colors.onSurface,
            ),
            selectedColor: colors.primary,
            backgroundColor: colors.surfaceContainerHighest,
            side: BorderSide(
              color: option == selected ? colors.primary : colors.outline,
            ),
          ),
      ],
    );
  }
}

/// Small label/value pair used inside summary cards.
class InfoTile extends StatelessWidget {
  const InfoTile({required this.label, required this.value, super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.titleSmall.copyWith(fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

/// Formats a money value as "R$ 1.234,56".
String brl(double value) {
  final fixed = value.abs().toStringAsFixed(2).split('.');
  final intPart = fixed[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return '${value < 0 ? '-' : ''}R\$ $intPart,${fixed[1]}';
}

/// Red message shown inside a form while its data cannot be saved.
class InlineError extends StatelessWidget {
  const InlineError({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      key: const Key('inline_error'),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.error.withValues(alpha: 0.12),
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: colors.error),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: colors.error, size: 20),
          const Gap.sm(),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: colors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
