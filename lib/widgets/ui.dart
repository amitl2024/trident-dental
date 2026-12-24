import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' as w show Text;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../data/lang.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../services/whatsapp.dart';
import '../theme/tokens.dart';

final _inr = NumberFormat('#,##,##0', 'en_IN');
String rupee(num v) => v < 0 ? '−₹${_inr.format(-v)}' : '₹${_inr.format(v)}';
String timeOf(DateTime d) => DateFormat('h:mm a').format(d);
String dateOf(DateTime d) => DateFormat('d MMM yyyy').format(d);
String shortDate(DateTime d) => DateFormat('d MMM').format(d);

bool isPhone(BuildContext c) => MediaQuery.sizeOf(c).width < T.phone;
bool isWide(BuildContext c) => MediaQuery.sizeOf(c).width >= T.wide;

final _devanagari = RegExp('[\u0900-\u097F]');

/// Text in the chosen language. Used in place of Flutter's own Text everywhere.
class Text extends StatelessWidget {
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  const Text(this.data, {super.key, this.style, this.textAlign, this.maxLines, this.overflow});
  @override
  Widget build(BuildContext context) {
    context.select<Store, Lang>((s) => s.lang); // repaint when the language changes
    final t = tr(data);
    final st = style ?? DefaultTextStyle.of(context).style;
    return w.Text(t, style: _devanagari.hasMatch(t) ? T.multi(st) : style, textAlign: textAlign, maxLines: maxLines, overflow: overflow);
  }
}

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

enum BtnKind { coral, teal, soft, ghost, danger, peach, clear, whatsapp }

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
      BtnKind.coral => (T.brand, Colors.white, T.brand),
      BtnKind.teal => (T.brand, Colors.white, T.brand),
      BtnKind.soft => (T.brandSoft, T.brand, T.brandSoft),
      BtnKind.peach => (T.peach, T.ink, T.peach),
      BtnKind.clear => (const Color(0x24FFFFFF), Colors.white, const Color(0x66FFFFFF)),
      BtnKind.ghost => (T.surface, T.ink, T.line),
      BtnKind.danger => (T.dangerSoft, T.danger, T.dangerSoft),
      BtnKind.whatsapp => (T.waSoft, T.wa, T.waSoft),
    };
    final h = big ? 52.0 : 44.0;
    final row = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[Icon(icon, color: fg, size: 18), const SizedBox(width: 8)] else if (kind == BtnKind.whatsapp) ...[const WaIcon(size: 20), const SizedBox(width: 8)],
        Flexible(
          child: Text(label,
              overflow: TextOverflow.ellipsis, style: T.body(big ? 15.5 : 14.5, color: fg, w: FontWeight.w600)),
        ),
      ],
    );
    return Press(
      onTap: onTap,
      child: Container(
        height: h,
        padding: EdgeInsets.symmetric(horizontal: big ? 12 : 16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: border),
        ),
        child: row,
      ),
    );
  }
}

/// The WhatsApp mark: a speech bubble with a handset.
class WaIcon extends StatelessWidget {
  final double size;
  const WaIcon({super.key, this.size = 20});
  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: const _WaBubble(),
        child: SizedBox.square(
          dimension: size,
          child: Align(alignment: const Alignment(0.08, -0.1), child: Icon(Icons.call, size: size * 0.52, color: T.wa)),
        ),
      );
}

class _WaBubble extends CustomPainter {
  const _WaBubble();
  @override
  void paint(Canvas c, Size z) {
    final w = z.width;
    final ring = Rect.fromCircle(center: Offset(w * 0.525, w * 0.475), radius: w * 0.415);
    // Round almost all the way, then out to the tail at the bottom left.
    final p = Path()
      ..addArc(ring, 2.72, 5.55)
      ..lineTo(w * 0.07, w * 0.93)
      ..close();
    c.drawPath(
      p,
      Paint()
        ..color = T.wa
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.09
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_WaBubble old) => false;
}

/// Small square WhatsApp button for tight rows.
class WaButton extends StatelessWidget {
  final VoidCallback onTap;
  final double size;
  const WaButton({super.key, required this.onTap, this.size = 38});
  @override
  Widget build(BuildContext context) => Tooltip(
        message: 'WhatsApp',
        child: Press(
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: T.waSoft, borderRadius: BorderRadius.circular(10)),
            child: const WaIcon(),
          ),
        ),
      );
}

/// Opens the patient's chat with the message typed in. [then] runs only if it opened.
Future<void> sendWhatsApp(BuildContext context, Patient p, String text, {VoidCallback? then}) async {
  final ok = await WhatsApp.open(p.phone, text);
  if (ok) {
    then?.call();
  } else if (context.mounted) {
    toast(context, WhatsApp.number(p.phone) == null ? 'Check the mobile number' : 'WhatsApp did not open', icon: Icons.error_outline_rounded);
  }
}

/// Round icon button with a label underneath – used where reading is hard.
class IconAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const IconAction(this.icon, this.label, {super.key, this.onTap});
  @override
  Widget build(BuildContext context) => Press(
        onTap: onTap,
        child: SizedBox(
          width: 76,
          child: Column(children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: T.line)),
              child: Icon(icon, size: 24, color: T.brand),
            ),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: T.body(13, color: T.inkSoft, w: FontWeight.w500)),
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
        borderRadius: BorderRadius.circular(20),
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
  final Widget? leading;
  const Pill(this.label, {super.key, this.on = false, this.onTap, this.icon, this.leading, this.color = T.brand, this.big = false});
  @override
  Widget build(BuildContext context) => Press(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: big ? 44 : 40,
          padding: EdgeInsets.symmetric(horizontal: big ? 16 : 12),
          decoration: BoxDecoration(
            color: on ? T.brand : T.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: on ? T.brand : T.line),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (leading != null && !on) ...[leading!, const SizedBox(width: 8)] else if (icon != null || on) ...[Icon(on ? Icons.check_rounded : icon, size: 16, color: on ? Colors.white : T.inkFaint), const SizedBox(width: 6)],
            Text(label, style: T.body(big ? 14.5 : 13.5, color: on ? Colors.white : T.ink, w: on ? FontWeight.w600 : FontWeight.w500)),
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
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: T.brandSoft, shape: BoxShape.circle),
      child: Text(p.initials, style: T.body(size * 0.34, color: T.brand, w: FontWeight.w500)),
    );
  }
}

class BranchTag extends StatelessWidget {
  final Branch b;
  const BranchTag(this.b, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: T.dangerSoft, borderRadius: BorderRadius.circular(6)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.warning_amber_rounded, size: 13, color: T.danger),
          const SizedBox(width: 4),
          Flexible(child: Text(text, style: T.body(12, color: T.danger, w: FontWeight.w500))),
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
          Expanded(child: Text(text, style: T.body(15, w: FontWeight.w600))),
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
      if (sub != null) ...[const SizedBox(height: 2), Text(sub!, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(14, color: T.inkFaint))],
    ]);
    return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      Expanded(child: text),
      for (final a in actions) Padding(padding: const EdgeInsets.only(left: 8), child: a),
    ]);
  }
}

/// Too narrow to keep a page's filters on one row.
bool isTight(BuildContext c) => MediaQuery.sizeOf(c).width < 760;

/// ‹ December 2026 › in one 44-high control. Fills the width it is given.
class DateStepper extends StatelessWidget {
  final String label;
  final VoidCallback? onPrev, onNext;
  const DateStepper(this.label, {super.key, this.onPrev, this.onNext});
  @override
  Widget build(BuildContext context) {
    Widget arrow(IconData i, String tip, VoidCallback? f) => Tooltip(
          message: tr(tip),
          child: Press(onTap: f, child: Container(width: 40, height: 42, color: Colors.transparent, child: Icon(i, size: 24, color: T.ink))),
        );
    return Container(
      height: 44,
      decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: T.line)),
      child: Row(children: [
        arrow(Icons.chevron_left_rounded, 'Back', onPrev),
        Expanded(
          child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1, style: T.body(15, w: FontWeight.w600)))),
        ),
        arrow(Icons.chevron_right_rounded, 'Next', onNext),
      ]),
    );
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
            decoration: const BoxDecoration(color: T.brandSoft, shape: BoxShape.circle),
            child: Icon(icon, color: T.brand, size: 28),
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
      padding: EdgeInsets.fromLTRB(phone ? 16 : 36, phone ? 16 : 32, phone ? 16 : 36, phone ? 120 : 48),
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
          padding: const EdgeInsets.fromLTRB(24, 16, 12, 8),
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
          const SizedBox(height: 8),
          Container(width: 44, height: 5, decoration: BoxDecoration(color: T.line, borderRadius: BorderRadius.circular(8))),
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
        padding: const EdgeInsets.all(12),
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
    content: Row(children: [Icon(icon, color: T.brandSoft), const SizedBox(width: 12), Expanded(child: Text(msg))]),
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
        Text(label, style: T.body(14, color: T.inkSoft, w: FontWeight.w500)),
        const SizedBox(height: 8),
        TextField(
          controller: ctrl,
          keyboardType: type,
          maxLines: lines,
          onChanged: onChanged,
          autofocus: autofocus,
          inputFormatters: formatters,
          style: T.body(16, w: FontWeight.w500),
          decoration: InputDecoration(hintText: hint == null ? null : tr(hint!), prefixIcon: icon == null ? null : Icon(icon, color: T.inkFaint, size: 20)),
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
        padding: EdgeInsets.symmetric(horizontal: big ? 8 : 8, vertical: big ? 4 : 4),
        decoration: BoxDecoration(color: T.brandSoft, borderRadius: BorderRadius.circular(8)),
        child: Text('#$n', style: T.num(big ? 14 : 12.5, color: T.brand, w: FontWeight.w600)),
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
        decoration: BoxDecoration(color: T.sunk, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onTap(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: T.ease,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == index ? T.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: i == index ? T.lift : null,
                  ),
                  child: Text(labels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: T.body(14, color: i == index ? T.ink : T.inkSoft, w: i == index ? FontWeight.w600 : FontWeight.w500)),
                ),
              ),
            ),
        ]),
      );
}
