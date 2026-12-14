import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/models.dart';

extension TrX on BuildContext {
  /// Inline bilingual string: Persian first, English second.
  String tr(String fa, String en) => isFa ? fa : en;
}

TextStyle ts(BuildContext c, double size, {FontWeight w = FontWeight.w400, Color? color, double? height}) =>
    TextStyle(fontSize: size, fontWeight: w, color: color ?? c.c.ink, height: height, fontFamily: 'Vazirmatn');

/// White header bar under the status bar (72 px in the design).
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.subtitle, this.back = false, this.trailing});
  final String title;
  final String? subtitle;
  final bool back;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.c;
    return Container(
      decoration: BoxDecoration(color: p.surface, border: Border(bottom: BorderSide(color: p.outline))),
      padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 12, 16, 12),
      child: Row(children: [
        if (back) ...[
          SquareIconButton(icon: Icons.arrow_back_ios_new_rounded, onTap: () => Navigator.maybePop(context), tooltip: context.tr('بازگشت', 'Back')),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(title, style: ts(context, 17, w: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
            if (subtitle != null) Text(subtitle!, style: ts(context, 12, color: p.mute), maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
        ?trailing,
      ]),
    );
  }
}

class SquareIconButton extends StatelessWidget {
  const SquareIconButton({super.key, required this.icon, required this.onTap, this.tooltip, this.round = false, this.badge = false});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final bool round, badge;

  @override
  Widget build(BuildContext context) {
    final p = context.c;
    final btn = Material(
      color: round ? p.background : p.primaryContainer,
      shape: round ? const CircleBorder() : RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        customBorder: round ? const CircleBorder() : RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onTap: onTap,
        child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 20, color: round ? p.ink : p.primary)),
      ),
    );
    return Tooltip(
      message: tooltip ?? '',
      child: Stack(clipBehavior: Clip.none, children: [
        btn,
        if (badge)
          PositionedDirectional(top: 6, end: 8, child: Container(width: 8, height: 8, decoration: BoxDecoration(color: p.overdue, shape: BoxShape.circle))),
      ]),
    );
  }
}

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(12), this.color, this.border, this.accent, this.radius = AppRadius.card});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color, border, accent;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = context.c;
    Widget content = Padding(padding: padding, child: child);
    if (accent != null) {
      content = IntrinsicHeight(
        // accent bar on the leading edge (right in RTL, left in LTR) as in the design
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(width: 5, margin: const EdgeInsetsDirectional.only(start: 12, top: 12, bottom: 12), decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(3))),
          Expanded(child: content),
        ]),
      );
    }
    return Material(
      color: color ?? p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius), side: BorderSide(color: border ?? p.outline)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: content),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 8),
      child: Row(children: [
        Expanded(child: Text(title, style: ts(context, 14, w: FontWeight.w700))),
        if (action != null)
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(action!, style: ts(context, 11, w: FontWeight.w700, color: context.c.primary)),
                Icon(Icons.chevron_left_rounded, size: 16, color: context.c.primary).flipForLtr(context),
              ]),
            ),
          ),
      ]),
    );
  }
}

extension FlipX on Widget {
  /// Chevron-like icons point "forward": left in RTL, right in LTR.
  Widget flipForLtr(BuildContext c) => Directionality.of(c) == TextDirection.ltr ? Transform.flip(flipX: true, child: this) : this;
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, required this.fg, required this.bg, this.border, this.size = 10});
  final String text;
  final Color fg, bg;
  final Color? border;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6), border: border == null ? null : Border.all(color: border!)),
        child: Text(text, style: ts(context, size, w: FontWeight.w700, color: fg)),
      );
}

class ProgressLine extends StatelessWidget {
  const ProgressLine(this.value, {super.key, this.color, this.height = 5});
  final double value;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.clamp(0, 1)),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
          builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: height, color: color ?? context.c.primary, backgroundColor: context.c.outline),
        ),
      );
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key, this.extendedTo});
  final TaskStatus status;
  final DateTime? extendedTo;

  @override
  Widget build(BuildContext context) {
    final p = context.c;
    switch (status) {
      case TaskStatus.completed:
        return Pill(context.tr('تکمیل‌شده', 'Completed'), fg: p.completed, bg: p.completedBg);
      case TaskStatus.overdue:
        return Pill(context.tr('دیرکرد', 'Overdue'), fg: p.overdue, bg: p.overdueBg);
      case TaskStatus.extended:
        final label = extendedTo == null ? context.tr('تمدید شده', 'Extended') : context.tr('تمدید تا ${context.shortDate(extendedTo!)}', 'Extended');
        return Pill(label, fg: p.extended, bg: p.extendedBg, border: p.extendedBorder);
      case TaskStatus.inProgress:
        return Pill(context.tr('در حال انجام', 'In progress'), fg: p.inProgress, bg: p.primaryContainer);
      case TaskStatus.notStarted:
        return Pill(context.tr('شروع نشده', 'Not started'), fg: p.notStarted, bg: p.surfaceAlt);
    }
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.subtitle, this.action, this.onAction});
  final IconData icon;
  final String title;
  final String? subtitle, action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 88, height: 88, decoration: BoxDecoration(color: p.primaryContainer, shape: BoxShape.circle), child: Icon(icon, size: 38, color: p.primary)),
        const SizedBox(height: 14),
        Text(title, style: ts(context, 15, w: FontWeight.w700), textAlign: TextAlign.center),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: ts(context, 12, color: p.mute), textAlign: TextAlign.center),
        ],
        if (action != null) ...[
          const SizedBox(height: 16),
          FilledButton.icon(onPressed: onAction, icon: const Icon(Icons.add_rounded), label: Text(action!), style: FilledButton.styleFrom(minimumSize: const Size(180, 46))),
        ],
      ]),
    );
  }
}

/// Segmented control used for theme / filters (pill group).
class Segmented<T> extends StatelessWidget {
  const Segmented({super.key, required this.items, required this.value, required this.onChanged});
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.c;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: p.background, borderRadius: BorderRadius.circular(10), border: Border.all(color: p.outline)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (final it in items)
          GestureDetector(
            onTap: () => onChanged(it.$1),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: it.$1 == value ? p.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: it.$1 == value ? p.outline : Colors.transparent),
              ),
              child: Text(it.$2, style: ts(context, 11, w: it.$1 == value ? FontWeight.w700 : FontWeight.w400, color: it.$1 == value ? p.primary : p.mute)),
            ),
          ),
      ]),
    );
  }
}

/// Filter chip row (rounded, primary when selected).
class ChipBar extends StatelessWidget {
  const ChipBar({super.key, required this.labels, required this.selected, required this.onSelect});
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.c;
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final on = i == selected;
          return GestureDetector(
            onTap: () => onSelect(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? p.primary : p.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: on ? p.primary : p.outline),
              ),
              child: Text(labels[i], style: ts(context, 12, w: on ? FontWeight.w700 : FontWeight.w400, color: on ? (Theme.of(context).brightness == Brightness.dark ? p.background : Colors.white) : p.mute)),
            ),
          );
        },
      ),
    );
  }
}

Future<T?> showAppSheet<T>(BuildContext context, Widget child) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (c) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom), child: child),
    );

void toast(BuildContext context, String msg) =>
    ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(msg)));

Future<bool> confirm(BuildContext context, {required String title, required String body, required String ok, bool danger = false}) async {
  final p = context.c;
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title, style: ts(c, 16, w: FontWeight.w700)),
      content: Text(body, style: ts(c, 13, color: p.mute)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.tr('انصراف', 'Cancel'))),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(100, 44), backgroundColor: danger ? p.overdue : p.primary),
          onPressed: () => Navigator.pop(c, true),
          child: Text(ok),
        ),
      ],
    ),
  );
  return r ?? false;
}
