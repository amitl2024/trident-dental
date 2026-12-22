import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../theme/tokens.dart';
import '../widgets/ui.dart';
import 'shell.dart';

/// Sign in: pick a desk, enter a 4-digit PIN. One screen, as in the Stitch design.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  User? picked;
  String pin = '';
  bool wrong = false;
  late final AnimationController shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void dispose() {
    shake.dispose();
    super.dispose();
  }

  void _submit() {
    final u = picked ?? context.read<Store>().users.first;
    if (pin.length < 4) return;
    if (pin == u.pin) {
      context.read<Store>().login(u);
    } else {
      HapticFeedback.heavyImpact();
      shake.forward(from: 0);
      setState(() {
        wrong = true;
        pin = '';
      });
    }
  }

  void _key(String k) {
    setState(() {
      wrong = false;
      if (k == '<') {
        if (pin.isNotEmpty) pin = pin.substring(0, pin.length - 1);
      } else if (k == 'c') {
        pin = '';
      } else if (pin.length < 4) {
        pin += k;
      }
    });
    if (pin.length == 4) Future.delayed(const Duration(milliseconds: 180), () => mounted ? _submit() : null);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    picked ??= s.users.first;
    final u = picked!;
    final who = u.isDoctor ? 'Doctor (Admin)' : '${s.branch(u.branchId!).name} front desk';
    final wide = MediaQuery.sizeOf(context).width >= 980;

    final card = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Rise(
          child: Column(children: [
            const TridentMark(size: 52),
            const SizedBox(height: 14),
            Text('Trident Dental Clinic', textAlign: TextAlign.center, style: T.display(24)),
            const SizedBox(height: 4),
            Text('Choose your desk and enter 4-digit PIN', textAlign: TextAlign.center, style: T.body(14, color: T.inkFaint)),
          ]),
        ),
        const SizedBox(height: 26),
        Text('Who is signing in?', style: T.body(13.5, color: T.inkSoft, w: FontWeight.w700)),
        const SizedBox(height: 10),
        Rise(
          index: 1,
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.6,
            children: [
              for (final x in s.users)
                _Desk(
                  title: x.isDoctor ? 'Doctor' : s.branch(x.branchId!).name,
                  sub: x.isDoctor ? 'All branches' : 'Front desk',
                  icon: x.isDoctor ? Icons.medical_services_outlined : Icons.storefront_outlined,
                  on: x == u,
                  onTap: () => setState(() {
                    picked = x;
                    pin = '';
                    wrong = false;
                  }),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Rise(
          index: 2,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: T.line), boxShadow: T.lift),
            child: Column(children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(wrong ? 'Wrong PIN, try again' : '$who · Enter PIN',
                    key: ValueKey('$who$wrong'), style: T.body(13.5, color: wrong ? T.danger : T.teal, w: FontWeight.w700)),
              ),
              const SizedBox(height: 12),
              AnimatedBuilder(
                animation: shake,
                builder: (_, c) {
                  final t = shake.value;
                  final dx = t == 0 ? 0.0 : 10 * (1 - t) * (((t * 8).floor().isEven) ? 1 : -1);
                  return Transform.translate(offset: Offset(dx, 0), child: c);
                },
                child: _Dots(filled: pin.length, wrong: wrong),
              ),
              const SizedBox(height: 16),
              _Keypad(onKey: _key),
              const SizedBox(height: 14),
              Btn('Sign in', icon: Icons.arrow_forward_rounded, big: true, expand: true, onTap: pin.length == 4 ? _submit : null),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        Text('Demo PINs: doctor 1111, Sangli 2222, Miraj 3333, Kupwad 4444', textAlign: TextAlign.center, style: T.body(12, color: T.inkFaint)),
      ]),
    );

    return Scaffold(
      body: Focus(
        autofocus: true,
        onKeyEvent: (n, e) {
          if (e is! KeyDownEvent) return KeyEventResult.ignored;
          final c = e.character;
          if (c != null && RegExp(r'^\d$').hasMatch(c)) {
            _key(c);
            return KeyEventResult.handled;
          }
          if (e.logicalKey == LogicalKeyboardKey.backspace) {
            _key('<');
            return KeyEventResult.handled;
          }
          if (e.logicalKey == LogicalKeyboardKey.enter) {
            _submit();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: wide
            ? Row(children: [
                const Expanded(flex: 5, child: _Brand()),
                Expanded(flex: 6, child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(40), child: card))),
              ])
            : SafeArea(
                child: Center(
                  child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(18, 24, 18, 24), child: card),
                ),
              ),
      ),
    );
  }
}

class _Desk extends StatelessWidget {
  final String title, sub;
  final IconData icon;
  final bool on;
  final VoidCallback onTap;
  const _Desk({required this.title, required this.sub, required this.icon, required this.on, required this.onTap});
  @override
  Widget build(BuildContext context) => Press(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: T.ease,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: on ? T.tealSoft : T.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: on ? T.teal : T.line, width: on ? 1.5 : 1),
          ),
          child: Row(children: [
            Icon(icon, size: 20, color: on ? T.teal : T.inkSoft),
            const SizedBox(width: 10),
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(14.5, color: on ? T.teal : T.ink, w: FontWeight.w700)),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(12, color: on ? T.teal : T.inkFaint)),
              ]),
            ),
          ]),
        ),
      );
}

class _Brand extends StatelessWidget {
  const _Brand();
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF00726B), T.teal]),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
              child: CustomPaint(painter: ToothPainter(color: Colors.white)),
            ),
            const SizedBox(width: 10),
            Text('Trident Dental', style: T.display(18, color: Colors.white)),
          ]),
          const Spacer(),
          const Center(child: _QueuePreview()),
          const Spacer(),
          Text('Calm, simple care\nfor every patient', style: T.display(40, color: Colors.white)),
          const SizedBox(height: 12),
          Text('Patient records, visits and billing for the doctor and the three front desks',
              style: T.body(16, color: Colors.white.withValues(alpha: 0.75), height: 1.5)),
          const SizedBox(height: 28),
          Row(children: [
            for (final (n, a) in [('Sangli', 'Vishrambag'), ('Miraj', 'Market Yard'), ('Kupwad', 'MIDC Road')])
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(n, style: T.body(14.5, color: Colors.white, w: FontWeight.w700)),
                  Text(a, style: T.body(13, color: Colors.white.withValues(alpha: 0.6))),
                ]),
              ),
          ]),
        ]),
      ),
    );
  }
}

/// A glimpse of the Today board, with plausible data.
class _QueuePreview extends StatelessWidget {
  const _QueuePreview();
  @override
  Widget build(BuildContext context) {
    const rows = [
      (14, 'Aarav Deshmukh', 'Root canal', 'In chair'),
      (15, 'Priya Kulkarni', 'Scaling', 'Waiting'),
      (16, 'Rajesh Patil', 'Crown fitting', 'Waiting'),
    ];
    return Container(
      width: 380,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(20), boxShadow: T.float),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Text('Today · Sangli', style: T.display(16)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: T.tealSoft, borderRadius: BorderRadius.circular(999)),
            child: Text('18 visits', style: T.body(12, color: T.teal, w: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 6),
        for (final r in rows)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: r.$4 == 'In chair' ? T.tealSoft : T.sunk, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              TokenChip(r.$1),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r.$2, style: T.body(13.5, w: FontWeight.w700)),
                  Text(r.$3, style: T.body(12, color: T.inkFaint)),
                ]),
              ),
              Text(r.$4, style: T.body(12, color: r.$4 == 'In chair' ? T.teal : T.inkSoft, w: FontWeight.w700)),
            ]),
          ),
      ]),
    );
  }
}

class _Dots extends StatelessWidget {
  final int filled;
  final bool wrong;
  const _Dots({required this.filled, required this.wrong});
  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(4, (i) {
          final on = i < filled;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: T.ease,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            width: on ? 14 : 12,
            height: on ? 14 : 12,
            decoration: BoxDecoration(color: wrong ? T.danger : (on ? T.teal : T.line), shape: BoxShape.circle),
          );
        }),
      );
}

class _Keypad extends StatelessWidget {
  final ValueChanged<String> onKey;
  const _Keypad({required this.onKey});
  @override
  Widget build(BuildContext context) {
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'c', '0', '<'];
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.75,
      children: keys.map((k) {
        final side = k == 'c' || k == '<';
        return Press(
          scale: 0.94,
          onTap: () => onKey(k),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: side ? T.surface : T.sunk,
              borderRadius: BorderRadius.circular(14),
              border: side ? Border.all(color: T.line) : null,
            ),
            child: k == '<'
                ? const Icon(Icons.backspace_outlined, color: T.inkSoft, size: 20)
                : k == 'c'
                    ? Text('Clear', style: T.body(14, color: T.inkSoft, w: FontWeight.w600))
                    : Text(k, style: T.display(22, w: FontWeight.w600)),
          ),
        );
      }).toList(),
    );
  }
}

/// A tiny tooth glyph – the app's mark.
class ToothPainter extends CustomPainter {
  final Color color;
  ToothPainter({required this.color});
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final p = Path()
      ..moveTo(w * 0.28, h * 0.30)
      ..cubicTo(w * 0.28, h * 0.20, w * 0.40, h * 0.20, w * 0.50, h * 0.26)
      ..cubicTo(w * 0.60, h * 0.20, w * 0.72, h * 0.20, w * 0.72, h * 0.30)
      ..cubicTo(w * 0.73, h * 0.45, w * 0.68, h * 0.52, w * 0.66, h * 0.62)
      ..cubicTo(w * 0.64, h * 0.74, w * 0.60, h * 0.80, w * 0.57, h * 0.78)
      ..cubicTo(w * 0.54, h * 0.76, w * 0.54, h * 0.62, w * 0.50, h * 0.60)
      ..cubicTo(w * 0.46, h * 0.62, w * 0.46, h * 0.76, w * 0.43, h * 0.78)
      ..cubicTo(w * 0.40, h * 0.80, w * 0.36, h * 0.74, w * 0.34, h * 0.62)
      ..cubicTo(w * 0.32, h * 0.52, w * 0.27, h * 0.45, w * 0.28, h * 0.30)
      ..close();
    c.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
