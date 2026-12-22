import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../data/models.dart';
import '../theme/tokens.dart';

final _inr = NumberFormat('#,##,##0', 'en_IN');
String rupee(num v) => v < 0 ? '−₹${_inr.format(-v)}' : '₹${_inr.format(v)}';
String timeOf(DateTime d) => DateFormat('h:mm a').format(d);
String dateOf(DateTime d) => DateFormat('d MMM yyyy').format(d);
String shortDate(DateTime d) => DateFormat('d MMM').format(d);

bool isPhone(BuildContext c) => MediaQuery.sizeOf(c).width < T.phone;
bool isWide(BuildContext c) => MediaQuery.sizeOf(c).width >= T.wide;

/// Anything tappable gets a soft press-down instead of a material ripple.
class Press extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  const Press({super.key, required this.child, this.onTap, this.scale = 0.97});
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false;
  bool _hover = false;
  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: enabled ? () => setState(() => _down = false) : null,
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTap: enabled
            ? () {
                HapticFeedback.selectionClick();
                widget.onTap!();
              }
            : null,
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: AnimatedOpacity(
            opacity: enabled ? (_hover && !_down ? 0.92 : 1) : 0.45,
            duration: const Duration(milliseconds: 120),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

enum BtnKind { coral, teal, soft, ghost, danger }

class Btn extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final BtnKind kind;
  final bool big;
  final bool expand;
  const Btn(this.label, {super.key, this.icon, this.onTap, this.kind = BtnKind.teal, this.big = false, this.expand = false});

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (kind) {
      BtnKind.coral => (T.teal, Colors.white, T.teal),
      BtnKind.teal => (T.teal, Colors.white, T.teal),
      BtnKind.soft => (T.tealSoft, T.teal, T.tealSoft),
      BtnKind.ghost => (T.surface, T.ink, T.line),
      BtnKind.danger => (T.dangerSoft, T.danger, T.dangerSoft),
    };
    final h = big ? 52.0 : 46.0;
    final row = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[Icon(icon, color: fg, size: 18), const SizedBox(width: 8)],
        Flexible(
          child: Text(label,
              overflow: TextOverflow.ellipsis, style: T.body(big ? 15.5 : 14.5, color: fg, w: FontWeight.w700)),
        ),
      ],
    );
    return Press(
      onTap: onTap,
      child: Container(
        height: h,
        padding: EdgeInsets.symmetric(horizontal: big ? 20 : 16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
          boxShadow: bg == T.teal ? const [BoxShadow(color: Color(0x29005F59), blurRadius: 12, offset: Offset(0, 4))] : null,
        ),
        child: row,
      ),
    );
  }
}

/// Round icon button with a label underneath – used where reading is hard.
class IconAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color color;
  const IconAction(this.icon, this.label, {super.key, this.onTap, this.color = T.teal});
  @override
  Widget build(BuildContext context) => Press(
        onTap: onTap,
        child: SizedBox(
          width: 76,
          child: Column(children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: T.tealSoft, borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: T.teal, size: 22),
            ),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(12.5, color: T.inkSoft, w: FontWeight.w600)),
          ]),
        ),
      );
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final VoidCallback? onTap;
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.color = T.surface, this.onTap});
  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: T.line.withValues(alpha: 0.7)),
        boxShadow: color == T.surface ? T.lift : null,
      ),
      child: child,
    );
    return onTap == null ? box : Press(onTap: onTap, scale: 0.99, child: box);
  }
}

class Pill extends StatelessWidget {
  final String label;
  final bool on;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color color;
  final bool big;
  const Pill(this.label, {super.key, this.on = false, this.onTap, this.icon, this.color = T.teal, this.big = false});
  @override
  Widget build(BuildContext context) => Press(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: big ? 44 : 38,
          padding: EdgeInsets.symmetric(horizontal: big ? 16 : 14),
          decoration: BoxDecoration(
            color: on ? T.teal : T.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: on ? T.teal : T.line),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null || on) ...[Icon(on ? Icons.check_rounded : icon, size: 16, color: on ? Colors.white : T.inkFaint), const SizedBox(width: 6)],
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: T.body(big ? 14.5 : 13.5, color: on ? Colors.white : T.ink, w: on ? FontWeight.w700 : FontWeight.w500)),
            ),
          ]),
        ),
      );
}

class Avatar extends StatelessWidget {
  final Patient p;
  final Color color;
  final double size;
  const Avatar(this.p, {super.key, required this.color, this.size = 46});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: T.tealSoft, shape: BoxShape.circle),
        child: Text(p.initials, style: T.display(size * 0.36, color: T.teal)),
      );
}

class BranchTag extends StatelessWidget {
  final Branch b;
  const BranchTag(this.b, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: T.sunk2, borderRadius: BorderRadius.circular(6)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: b.color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(b.name, style: T.body(12, color: T.inkSoft, w: FontWeight.w500)),
        ]),
      );
}

class AlertTag extends StatelessWidget {
  final String text;
  const AlertTag(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: T.dangerSoft, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.warning_amber_rounded, size: 13, color: T.danger),
          const SizedBox(width: 4),
          Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(12, color: T.danger, w: FontWeight.w600))),
        ]),
      );
}

class Label extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const Label(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          Expanded(child: Text(text, style: T.body(15, w: FontWeight.w700))),
          if (trailing != null) trailing!,
        ]),
      );
}

class PageHead extends StatelessWidget {
  final String title;
  final String? sub;
  final List<Widget> actions;
  const PageHead(this.title, {super.key, this.sub, this.actions = const []});
  @override
  Widget build(BuildContext context) {
    final phone = isPhone(context);
    final text = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: T.display(phone ? 28 : 34)),
      if (sub != null) ...[const SizedBox(height: 2), Text(sub!, style: T.body(14, color: T.inkFaint))],
    ]);
    if (phone || actions.isEmpty) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        text,
        if (actions.isNotEmpty) ...[const SizedBox(height: 16), Wrap(spacing: 10, runSpacing: 10, children: actions)],
      ]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Expanded(child: text),
      Wrap(spacing: 10, children: actions),
    ]);
  }
}

class Empty extends StatelessWidget {
  final IconData icon;
  final String text;
  const Empty(this.icon, this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 36),
        child: Column(children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(color: T.tealSoft, shape: BoxShape.circle),
            child: Icon(icon, color: T.teal, size: 28),
          ),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center, style: T.body(15, color: T.inkSoft)),
        ]),
      );
}

/// Page body with max width and responsive padding.
class PageBody extends StatelessWidget {
  final List<Widget> children;
  final double max;
  const PageBody({super.key, required this.children, this.max = 1240});
  @override
  Widget build(BuildContext context) {
    final phone = isPhone(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(phone ? 18 : 36, phone ? 18 : 34, phone ? 18 : 36, phone ? 120 : 48),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: max),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
      ],
    );
  }
}

/// Bottom sheet on phones, a side panel on tablets and laptops.
Future<R?> showPanel<R>(BuildContext context, {required String title, required Widget Function(BuildContext) builder, double width = 560}) {
  final phone = isPhone(context);
  Widget frame(BuildContext c) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 12, 8),
          child: Row(children: [
            Expanded(child: Text(title, style: T.display(22))),
            IconButton(
              onPressed: () => Navigator.pop(c),
              icon: const Icon(Icons.close_rounded),
              style: IconButton.styleFrom(backgroundColor: T.surface, foregroundColor: T.ink, fixedSize: const Size(44, 44), side: const BorderSide(color: T.line)),
            ),
          ]),
        ),
        Expanded(child: builder(c)),
      ]);
  if (phone) {
    return showModalBottomSheet<R>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: T.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => SizedBox(
        height: MediaQuery.sizeOf(c).height * 0.94,
        child: Column(children: [
          const SizedBox(height: 10),
          Container(width: 44, height: 5, decoration: BoxDecoration(color: T.line, borderRadius: BorderRadius.circular(9))),
          Expanded(child: frame(c)),
        ]),
      ),
    );
  }
  return showGeneralDialog<R>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'close',
    barrierColor: T.ink.withValues(alpha: 0.28),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (c, a1, a2) => Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Material(
          color: T.bg,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(width: width, height: double.infinity, child: frame(c)),
        ),
      ),
    ),
    transitionBuilder: (c, a, s, child) => SlideTransition(
      position: Tween(begin: const Offset(0.12, 0), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
      child: FadeTransition(opacity: a, child: child),
    ),
  );
}

void toast(BuildContext c, String msg, {IconData icon = Icons.check_circle_rounded}) {
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(
    content: Row(children: [Icon(icon, color: T.tealSoft), const SizedBox(width: 12), Expanded(child: Text(msg))]),
    duration: const Duration(seconds: 2),
  ));
}

class Field extends StatelessWidget {
  final String label;
  final TextEditingController? ctrl;
  final String? hint;
  final TextInputType? type;
  final IconData? icon;
  final int lines;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? formatters;
  final bool autofocus;
  const Field(this.label,
      {super.key, this.ctrl, this.hint, this.type, this.icon, this.lines = 1, this.onChanged, this.formatters, this.autofocus = false});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: T.body(13.5, color: T.inkSoft, w: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(
          controller: ctrl,
          keyboardType: type,
          maxLines: lines,
          onChanged: onChanged,
          autofocus: autofocus,
          inputFormatters: formatters,
          style: T.body(16.5, w: FontWeight.w500),
          decoration: InputDecoration(hintText: hint, prefixIcon: icon == null ? null : Icon(icon, color: T.inkFaint, size: 20)),
        ),
      ]);
}


/// Gentle fade-and-rise when a card first appears. Staggered by [index].
class Rise extends StatelessWidget {
  final Widget child;
  final int index;
  const Rise({super.key, required this.child, this.index = 0});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 380 + 45 * index.clamp(0, 8)),
        curve: T.ease,
        builder: (_, v, c) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 10 * (1 - v)), child: c)),
        child: child,
      );
}

/// Counts a number up from zero when it first shows.
class CountUp extends StatelessWidget {
  final num value;
  final String Function(num) format;
  final TextStyle style;
  const CountUp(this.value, {super.key, required this.format, required this.style});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.toDouble()),
        duration: const Duration(milliseconds: 900),
        curve: T.ease,
        builder: (_, v, __) => Text(format(v.round()), style: style),
      );
}

/// "#15"-style token chip in mono on mint.
class TokenChip extends StatelessWidget {
  final int n;
  final bool big;
  const TokenChip(this.n, {super.key, this.big = false});
  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: big ? 10 : 7, vertical: big ? 5 : 3),
        decoration: BoxDecoration(color: T.tealSoft, borderRadius: BorderRadius.circular(8)),
        child: Text('#$n', style: T.num(big ? 14 : 12.5, color: T.teal, w: FontWeight.w700)),
      );
}

/// Mint segmented control (white thumb on mint track), as in the designs.
class Segmented extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onTap;
  const Segmented({super.key, required this.labels, required this.index, required this.onTap});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: T.sunk2, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onTap(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: T.ease,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == index ? T.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: i == index ? T.lift : null,
                  ),
                  child: Text(labels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: T.body(13.5, color: i == index ? T.ink : T.inkSoft, w: i == index ? FontWeight.w700 : FontWeight.w500)),
                ),
              ),
            ),
        ]),
      );
}
