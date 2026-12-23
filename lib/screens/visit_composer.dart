import 'dart:typed_data';
import 'package:flutter/material.dart' hide Text;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../data/catalog.dart';
import '../data/lang.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../services/printer.dart';
import '../services/voice.dart';
import '../theme/tokens.dart';
import '../widgets/dental.dart';
import '../widgets/ui.dart';
import '../widgets/xray_zone.dart';

Future<void> openVisitComposer(BuildContext context, Patient p) =>
    showPanel(context, title: 'Visit note · ${p.name.split(' ').first}', width: 760, builder: (c) => _Composer(p: p));

class _Composer extends StatefulWidget {
  final Patient p;
  const _Composer({required this.p});
  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  final done = <String>{};
  final note = TextEditingController();
  final advice = TextEditingController();
  final xrays = <Uint8List>[];
  final rx = <RxItem>[];
  String lang = 'en_IN';
  bool listening = false;
  String _before = '';
  int? nextDays; // null = no next visit
  DateTime? nextPicked;
  TimeOfDay nextTime = const TimeOfDay(hour: 11, minute: 0);
  bool remind = true;

  @override
  void dispose() {
    if (listening) Voice.stop();
    super.dispose();
  }

  Future<void> _mic() async {
    if (listening) {
      await Voice.stop();
      setState(() => listening = false);
      return;
    }
    _before = note.text.isEmpty ? '' : '${note.text.trimRight()} ';
    final ok = await Voice.start(
      lang: lang,
      onText: (t, fin) {
        if (!mounted) return;
        setState(() {
          note.text = _before + t;
          note.selection = TextSelection.collapsed(offset: note.text.length);
          if (fin) listening = false;
        });
      },
    );
    if (!mounted) return;
    if (!ok) {
      toast(context, 'Voice works on phone, tablet and Chrome. Please allow the microphone.', icon: Icons.mic_off_rounded);
      return;
    }
    setState(() => listening = true);
  }

  DateTime? get nextAt {
    final d = nextPicked ?? (nextDays == null ? null : dayOf(DateTime.now()).add(Duration(days: nextDays!)));
    if (d == null) return null;
    return DateTime(d.year, d.month, d.day, nextTime.hour, nextTime.minute);
  }

  Future<void> _save({bool print = false}) async {
    final s = context.read<Store>();
    final now = DateTime.now();
    final v = Visit(
      id: newId(),
      patientId: widget.p.id,
      branchId: widget.p.branchId,
      date: now,
      treatments: done.toList(),
      note: note.text.trim(),
      xrays: [for (final x in xrays) Xray(id: newId(), bytes: x, label: 'X-ray ${DateFormat('d MMM').format(now)}', addedAt: now)],
      rx: rx,
      advice: advice.text.trim(),
    );
    s.addVisit(v);
    final at = nextAt;
    if (at != null) s.book(patientId: widget.p.id, start: at, reason: 'Follow-up', remind: remind);
    if (print && rx.isNotEmpty) {
      await Printer.prescription(widget.p, v, s.branch(widget.p.branchId), nextVisit: at);
    }
    if (!mounted) return;
    Navigator.pop(context);
    toast(context, at == null ? 'Visit saved' : 'Visit saved · next visit ${DateFormat('d MMM, h:mm a').format(at)}');
  }

  Widget _section(String n, String title, Widget child, {Widget? trailing}) => Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: T.ink, borderRadius: BorderRadius.circular(8)),
              child: Text(n, style: T.num(13, color: T.bg)),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: T.display(20))),
            if (trailing != null) trailing,
          ]),
          const SizedBox(height: 12),
          child,
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final phone = isPhone(context);
    return Column(children: [
      Expanded(
        child: ListView(
          padding: EdgeInsets.fromLTRB(phone ? 16 : 24, 8, phone ? 16 : 24, 24),
          children: [
            if (widget.p.alerts.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: T.dangerSoft, borderRadius: BorderRadius.circular(10)),
                child: Row(children: [
                  const Icon(Icons.warning_amber_rounded, color: T.danger),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Careful: ${widget.p.alerts.join(', ')}', style: T.body(15, color: T.danger, w: FontWeight.w600))),
                ]),
              ),
            _section(
              '1',
              'What was done?',
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final t in treatments)
                  Pill(t.name, leading: VisitIcon(t.name, size: 20), big: true, on: done.contains(t.name), onTap: () => setState(() => done.contains(t.name) ? done.remove(t.name) : done.add(t.name))),
              ]),
            ),
            _section(
              '2',
              'Notes',
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  _MicButton(on: listening, onTap: _mic),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(listening ? 'Listening, speak now' : 'Tap the mic and speak', style: T.body(16, w: FontWeight.w500, color: listening ? T.danger : T.ink)),
                      const SizedBox(height: 8),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        for (final (code, l) in [('en_IN', 'English'), ('mr_IN', 'मराठी'), ('hi_IN', 'हिंदी')])
                          Press(
                            onTap: () => setState(() => lang = code),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: lang == code ? T.ink : T.sunk,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(l, style: T.multi(T.body(14, color: lang == code ? T.bg : T.inkSoft, w: FontWeight.w500))),
                            ),
                          ),
                      ]),
                    ]),
                  ),
                ]),
                const SizedBox(height: 12),
                TextField(
                  controller: note,
                  maxLines: 5,
                  minLines: 3,
                  style: T.multi(T.body(16, height: 1.5)),
                  decoration: InputDecoration(hintText: tr('Your spoken words appear here. You can also type or fix them.')),
                ),
              ]),
            ),
            _section(
              '3',
              'X-ray',
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                XrayDrop(onImage: (b) => setState(() => xrays.add(b)), compact: true),
                if (xrays.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(spacing: 10, runSpacing: 10, children: [
                    for (final x in xrays) XrayThumb(x, onRemove: () => setState(() => xrays.remove(x))),
                  ]),
                ],
              ]),
            ),
            _section(
              '4',
              'Medicines',
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final r in rx) _RxRow(item: r, onChange: () => setState(() {}), onRemove: () => setState(() => rx.remove(r))),
                Text('Tap to add', style: T.body(14, color: T.inkFaint, w: FontWeight.w500)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final m in medicines.where((m) => !rx.any((r) => r.medicine == m)))
                    Press(
                      onTap: () => setState(() => rx.add(RxItem(medicine: m, when: m.contains('mouthwash') ? 'Rinse' : 'After food'))),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: T.line)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.add_rounded, size: 16, color: T.brand),
                          const SizedBox(width: 4),
                          Text(m, style: T.body(14, w: FontWeight.w500)),
                        ]),
                      ),
                    ),
                ]),
                const SizedBox(height: 16),
                TextField(
                  controller: advice,
                  style: T.body(16, w: FontWeight.w500),
                  decoration: InputDecoration(hintText: tr('Advice (optional)'), prefixIcon: Icon(Icons.tips_and_updates_outlined)),
                ),
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final a in ['Warm salt water rinse', 'Soft food for 1 day', 'No hot drinks today', 'Brush twice daily'])
                    ActionChip(
                      label: Text(a, style: T.body(13, color: T.inkSoft, w: FontWeight.w500)),
                      backgroundColor: T.sunk,
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                      onPressed: () => setState(() => advice.text = advice.text.isEmpty ? a : '${advice.text}. $a'),
                    ),
                ]),
              ]),
            ),
            _section(
              '5',
              'Next visit',
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final (d, l) in [(null, 'Not needed'), (3, '3 days'), (7, '1 week'), (14, '2 weeks'), (30, '1 month')])
                    Pill(l, big: true, on: nextPicked == null && nextDays == d, onTap: () => setState(() {
                      nextDays = d;
                      nextPicked = null;
                    })),
                  Pill(nextPicked == null ? 'Pick date' : DateFormat('d MMM').format(nextPicked!), big: true, icon: Icons.event_rounded, on: nextPicked != null, onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                      initialDate: DateTime.now().add(const Duration(days: 7)),
                    );
                    if (d != null) setState(() => nextPicked = d);
                  }),
                ]),
                if (nextAt != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: T.brandSoft, borderRadius: BorderRadius.circular(10)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        const Icon(Icons.event_available_rounded, color: T.brand),
                        const SizedBox(width: 8),
                        Expanded(child: Text(DateFormat('EEEE, d MMMM').format(nextAt!), style: T.body(16, color: T.brand, w: FontWeight.w600))),
                        Press(
                          onTap: () async {
                            final t = await showTimePicker(context: context, initialTime: nextTime);
                            if (t != null) setState(() => nextTime = t);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(10)),
                            child: Text(nextTime.format(context), style: T.num(15, color: T.brand)),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 8),
                      Row(children: [
                        Switch(value: remind, activeThumbColor: Colors.white, activeTrackColor: T.brand, onChanged: (v) => setState(() => remind = v)),
                        const SizedBox(width: 6),
                        Expanded(child: Text('Remind on WhatsApp the day before', style: T.body(15, color: T.ink, w: FontWeight.w500))),
                      ]),
                    ]),
                  ),
                ],
              ]),
            ),
          ],
        ),
      ),
      Container(
        padding: EdgeInsets.fromLTRB(phone ? 16 : 24, 12, phone ? 16 : 24, 16),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: T.line))),
        child: Row(children: [
          Expanded(child: Btn('Save', icon: Icons.check_rounded, kind: BtnKind.teal, big: true, expand: true, onTap: () => _save())),
          const SizedBox(width: 8),
          Expanded(
            child: Btn(phone ? 'Save + print' : 'Save and print Rx',
                icon: Icons.print_rounded, kind: BtnKind.coral, big: true, expand: true, onTap: rx.isEmpty ? null : () => _save(print: true)),
          ),
        ]),
      ),
    ]);
  }
}

class _MicButton extends StatefulWidget {
  final bool on;
  final VoidCallback onTap;
  const _MicButton({required this.on, required this.onTap});
  @override
  State<_MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<_MicButton> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Press(
        onTap: widget.onTap,
        child: SizedBox(
          width: 84,
          height: 84,
          child: AnimatedBuilder(
            animation: c,
            builder: (_, __) => Stack(alignment: Alignment.center, children: [
              if (widget.on)
                Container(
                  width: 64 + 20 * c.value,
                  height: 64 + 20 * c.value,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: T.danger.withValues(alpha: 0.25 * (1 - c.value))),
                ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: widget.on ? T.danger : T.brand,
                  shape: BoxShape.circle,
                  boxShadow: T.lift,
                ),
                child: Icon(widget.on ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 32),
              ),
            ]),
          ),
        ),
      );
}

class _RxRow extends StatelessWidget {
  final RxItem item;
  final VoidCallback onChange, onRemove;
  const _RxRow({required this.item, required this.onChange, required this.onRemove});

  Widget _choice<V>(List<V> opts, V cur, String Function(V) label, void Function(V) set) => Wrap(spacing: 6, runSpacing: 6, children: [
        for (final o in opts)
          Press(
            onTap: () {
              set(o);
              onChange();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: o == cur ? T.brand : T.sunk, borderRadius: BorderRadius.circular(10)),
              child: Text(label(o), style: T.body(14, color: o == cur ? Colors.white : T.inkSoft, w: FontWeight.w600)),
            ),
          ),
      ]);

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: T.line), boxShadow: T.lift),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.medication_outlined, color: T.brand),
            const SizedBox(width: 8),
            Expanded(child: Text(item.medicine, style: T.body(16, w: FontWeight.w600))),
            IconButton(onPressed: onRemove, icon: const Icon(Icons.close_rounded, color: T.inkFaint)),
          ]),
          const SizedBox(height: 6),
          _choice<String>(doses, item.dose, (d) => d, (d) => item.dose = d),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _choice<String>(whens, item.when, (w) => w, (w) => item.when = w)),
          ]),
          const SizedBox(height: 8),
          _choice<int>(dayOptions, item.days, (d) => '$d days', (d) => item.days = d),
        ]),
      );
}
