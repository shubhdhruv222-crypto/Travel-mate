import 'package:flutter/material.dart';
import '../../../../core/widgets/planner_button_style.dart';

InputDecoration plannerFieldDecoration(BuildContext context, {String? hint}) {
  final colors = Theme.of(context).colorScheme;
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    hintText: hint,
    counterText: '',
    filled: true,
    fillColor: colors.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    enabledBorder: border(colors.outlineVariant),
    disabledBorder: border(colors.outlineVariant.withValues(alpha: .5)),
    focusedBorder: border(colors.primary, 2),
    errorBorder: border(colors.error),
    focusedErrorBorder: border(colors.error, 2),
  );
}

ButtonStyle itineraryActionStyle(BuildContext context) =>
    plannerButtonStyle(context).copyWith(
      elevation: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? 0
            : states.contains(WidgetState.pressed)
            ? 6
            : states.contains(WidgetState.hovered) ||
                  states.contains(WidgetState.focused)
            ? 4
            : 2,
      ),
    );

class PlannerFieldLabel extends StatelessWidget {
  const PlannerFieldLabel({
    super.key,
    required this.label,
    required this.child,
  });
  final String label;
  final Widget child;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 2, bottom: 8),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
      child,
    ],
  );
}

class PlannerFormCard extends StatefulWidget {
  const PlannerFormCard({super.key, required this.child});
  final Widget child;
  @override
  State<PlannerFormCard> createState() => _PlannerFormCardState();
}

// The save action lives below the form in a lazy list. Preserve validation state
// when the form scrolls off-screen, as well as the entered controller values.
class _PlannerFormCardState extends State<PlannerFormCard>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Padding(padding: const EdgeInsets.all(20), child: widget.child),
    );
  }
}

class PlannerDateField extends StatelessWidget {
  const PlannerDateField({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: ListTileTheme(
            data: ListTileThemeData(
              iconColor: colors.primary,
              titleTextStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
              subtitleTextStyle: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class PlannerChoiceGroup extends StatelessWidget {
  const PlannerChoiceGroup({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final Map<String, String> options;
  final String value;
  final ValueChanged<String>? onChanged;
  @override
  Widget build(BuildContext context) => PlannerFieldLabel(
    label: label,
    child: Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final option in options.entries)
          PlannerChoice(
            label: option.value,
            selected: value == option.key,
            onTap: onChanged == null ? null : () => onChanged!(option.key),
          ),
      ],
    ),
  );
}

class PlannerChoice extends StatelessWidget {
  const PlannerChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final disabled = onTap == null;
    final foreground = disabled
        ? colors.onSurface.withValues(alpha: .38)
        : selected
        ? colors.onPrimary
        : colors.onSurface;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return Semantics(
      button: true,
      selected: selected,
      enabled: !disabled,
      child: AnimatedPhysicalModel(
        duration: duration,
        curve: Curves.easeOut,
        shape: BoxShape.rectangle,
        borderRadius: BorderRadius.circular(14),
        elevation: selected && !disabled ? 5 : 0,
        shadowColor: colors.primary.withValues(alpha: .35),
        color: selected && !disabled ? colors.primary : colors.surface,
        child: Material(
          color: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: selected ? colors.primary : colors.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (selected) ...[
                      Icon(
                        Icons.check_circle_rounded,
                        color: foreground,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        style: TextStyle(
                          color: foreground,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
