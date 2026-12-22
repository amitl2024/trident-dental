import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../data/catalog.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../theme/tokens.dart';
import '../widgets/camera.dart';
import '../widgets/signature_pad.dart';
import '../widgets/ui.dart';
import 'calendar.dart';
import 'today.dart';

void openNewPatient(BuildContext context, {String name = ''}) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => NewPatientScreen(initialName: name)));
}

class NewPatientScreen extends StatefulWidget {
  final String initialName;
  const NewPatientScreen({super.key, this.initialName = ''});
  @override
  State<NewPatientScreen> createState() => _NewPatientScreenState();
}

class _NewPatientScreenState extends State<NewPatientScreen> {
  int step = 0;
  late final name = TextEditingController(text: widget.initialName);
  final phone = TextEditingController();
  final age = TextEditingController();
  final address = TextEditingController();
  Gender? gender;
  final alerts = <String>{};
  final other = TextEditingController(); // a health problem that is not in the list
  bool typingOther = false;
  final docs = <Doc>[];
  final sig = SignatureController();
  String? branchId;
  Patient? saved;

  bool get detailsOk =>
      name.text.trim().length > 1 && phone.text.replaceAll(RegExp(r'\D'), '').length == 10 && int.tryParse(age.text) != null && gender != null;

  @override
  void initState() {
    super.initState();
    for (final c in [name, phone, age]) {
      c.addListener(() => setState(() {}));
    }
    sig.addListener(() => setState(() {}));
  }

  Future<void> _pick(String kind) async {
    final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf', 'webp']);
    if (files.isEmpty) return;
    final f = files.first;
    final bytes = await f.readAsBytes();
    if (!mounted) return;
    setState(() => docs.add(Doc(id: newId(), kind: kind, name: f.name, bytes: bytes, addedAt: DateTime.now())));
  }

  Future<void> _photo(String kind) async {
    final bytes = await takePhoto(context, title: kind);
    if (bytes == null || !mounted) return;
    setState(() => docs.add(Doc(id: newId(), kind: kind, name: photoName(), bytes: bytes, addedAt: DateTime.now())));
  }

  void _addOther() {
    final typed = other.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    setState(() {
      if (typed.isNotEmpty) {
        // "diabetes" typed by hand should tick the Diabetes button, not make a second one.
        alerts.add([...alertOptions, ...alerts].firstWhere((a) => a.toLowerCase() == typed.toLowerCase(), orElse: () => typed));
      }
      other.clear();
      typingOther = false;
    });
  }

  void _next() {
    if (step == 0) _addOther(); // keeps a typed problem even if Add was not pressed
    setState(() => step++);
  }

  Future<void> _save() async {
    final s = context.read<Store>();
    final png = await sig.toPng();
    final p = Patient(
      id: newId(),
      branchId: branchId ?? s.workingBranch,
      name: name.text.trim(),
      phone: phone.text.replaceAll(RegExp(r'\D'), ''),
      age: int.parse(age.text),
      gender: gender!,
      address: address.text.trim(),
      alerts: alerts.toList(),
      createdAt: DateTime.now(),
      docs: docs,
      signature: png,
      consentAt: DateTime.now(),
    );
    s.addPatient(p);
    setState(() => saved = p);
  }

  @override
  Widget build(BuildContext context) {
    final phoneLayout = isPhone(context);
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: EdgeInsets.fromLTRB(phoneLayout ? 12 : 28, 14, phoneLayout ? 12 : 28, 4),
            child: Row(children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
                style: IconButton.styleFrom(backgroundColor: T.sunk, fixedSize: const Size(48, 48)),
              ),
              const SizedBox(width: 14),
              Expanded(child: Text(saved == null ? 'New patient' : 'All done', style: T.display(phoneLayout ? 24 : 28))),
              if (saved == null && !phoneLayout) _Steps(step: step),
            ]),
          ),
          if (saved == null && phoneLayout) Padding(padding: const EdgeInsets.only(top: 8), child: _Steps(step: step)),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              child: KeyedSubtree(
                key: ValueKey(saved == null ? step : 9),
                child: saved != null ? _done(saved!) : [_details, _documents, _consent][step](),
              ),
            ),
          ),
          if (saved == null) _footer(),
        ]),
      ),
    );
  }

  Widget _wrap(List<Widget> children) => ListView(
        padding: EdgeInsets.symmetric(horizontal: isPhone(context) ? 18 : 28, vertical: 20),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
            ),
          )
        ],
      );

  Widget _details() {
    final s = context.read<Store>();
    final phone2 = isPhone(context);
    return _wrap([
      Text('Who is the patient?', style: T.display(phone2 ? 26 : 32)),
      const SizedBox(height: 22),
      Field('Full name', ctrl: name, hint: 'e.g. Sunita Jadhav', icon: Icons.person_outline_rounded, autofocus: widget.initialName.isEmpty),
      const SizedBox(height: 18),
      Row(children: [
        Expanded(
          flex: 3,
          child: Field('Mobile (WhatsApp)', ctrl: phone, hint: '10 digits', icon: Icons.phone_iphone_rounded, type: TextInputType.phone, formatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ]),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: Field('Age', ctrl: age, hint: 'Years', type: TextInputType.number, formatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(3),
          ]),
        ),
      ]),
      const SizedBox(height: 18),
      Text('Gender', style: T.body(14, color: T.inkSoft, w: FontWeight.w700)),
      const SizedBox(height: 8),
      Row(children: [
        for (final (g, l, ic) in [
          (Gender.male, 'Male', Icons.male_rounded),
          (Gender.female, 'Female', Icons.female_rounded),
          (Gender.other, 'Other', Icons.transgender_rounded),
        ]) ...[
          Expanded(
            child: Press(
              onTap: () => setState(() => gender = g),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                height: 64,
                decoration: BoxDecoration(
                  color: gender == g ? T.teal : T.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: gender == g ? T.teal : T.line, width: 1.3),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(ic, color: gender == g ? Colors.white : T.inkSoft),
                  const SizedBox(width: 8),
                  Text(l, style: T.body(16, color: gender == g ? Colors.white : T.ink, w: FontWeight.w700)),
                ]),
              ),
            ),
          ),
          if (g != Gender.other) const SizedBox(width: 10),
        ],
      ]),
      const SizedBox(height: 18),
      Field('Area / address', ctrl: address, hint: 'Optional', icon: Icons.place_outlined),
      const SizedBox(height: 24),
      Text('Any health problem?', style: T.body(14, color: T.inkSoft, w: FontWeight.w700)),
      const SizedBox(height: 4),
      Text('Tap all that apply. The doctor will see this in red.', style: T.body(13.5, color: T.inkFaint)),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final a in alertOptions)
          Pill(a, big: true, icon: Icons.add_rounded, color: T.danger, on: alerts.contains(a), onTap: () => setState(() => alerts.contains(a) ? alerts.remove(a) : alerts.add(a))),
        for (final a in alerts.where((a) => !alertOptions.contains(a)))
          Pill(a, big: true, on: true, onTap: () => setState(() => alerts.remove(a))),
        if (!typingOther) Pill('Other', big: true, icon: Icons.edit_outlined, onTap: () => setState(() => typingOther = true)),
      ]),
      if (typingOther) ...[
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: TextField(
              controller: other,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [LengthLimitingTextInputFormatter(40)],
              onSubmitted: (_) => _addOther(),
              style: T.body(16),
              decoration: const InputDecoration(hintText: 'Type the health problem, e.g. Epilepsy'),
            ),
          ),
          const SizedBox(width: 10),
          Btn('Add', icon: Icons.add_rounded, big: true, onTap: _addOther),
        ]),
      ],
      if (s.me!.isDoctor) ...[
        const SizedBox(height: 24),
        Text('Branch', style: T.body(14, color: T.inkSoft, w: FontWeight.w700)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final b in s.branches)
            Pill(b.name, big: true, color: b.color, icon: Icons.storefront_outlined, on: (branchId ?? s.workingBranch) == b.id, onTap: () => setState(() => branchId = b.id)),
        ]),
      ],
    ]);
  }

  Widget _documents() {
    const kinds = [
      ('Insurance card', Icons.health_and_safety_outlined),
      ('ID proof', Icons.badge_outlined),
      ('Old report / X-ray', Icons.description_outlined),
      ('Other', Icons.attach_file_rounded),
    ];
    return _wrap([
      Text('Upload papers', style: T.display(isPhone(context) ? 26 : 32)),
      const SizedBox(height: 6),
      Text('Take a photo or choose a file. You can skip this.', style: T.body(15.5, color: T.inkSoft)),
      const SizedBox(height: 22),
      LayoutBuilder(builder: (c, cons) {
        final cols = cons.maxWidth > 560 ? 4 : 2;
        final w = (cons.maxWidth - 12 * (cols - 1)) / cols;
        return Wrap(spacing: 12, runSpacing: 12, children: [
          for (final (k, ic) in kinds)
            SizedBox(
              width: w,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: T.line, width: 1.3)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: T.sunk, borderRadius: BorderRadius.circular(8)),
                      child: Icon(ic, color: T.inkSoft, size: 20),
                    ),
                    const Spacer(),
                    if (docs.any((d) => d.kind == k)) Text('${docs.where((d) => d.kind == k).length} added', style: T.body(12.5, color: T.good, w: FontWeight.w700)),
                  ]),
                  const SizedBox(height: 12),
                  Text(k, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(15, w: FontWeight.w800)),
                  const SizedBox(height: 10),
                  Btn('Take photo', icon: Icons.photo_camera_outlined, kind: BtnKind.soft, expand: true, onTap: () => _photo(k)),
                  const SizedBox(height: 8),
                  Btn('Choose file', icon: Icons.attach_file_rounded, kind: BtnKind.ghost, expand: true, onTap: () => _pick(k)),
                ]),
              ),
            ),
        ]);
      }),
      const SizedBox(height: 22),
      if (docs.isNotEmpty) ...[
        Text('Added', style: T.body(14, color: T.inkSoft, w: FontWeight.w700)),
        const SizedBox(height: 10),
        for (final d in docs)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: T.line)),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: d.isImage && d.bytes != null
                      ? Image.memory(d.bytes!, fit: BoxFit.cover)
                      : Container(color: T.sunk, child: const Icon(Icons.picture_as_pdf_outlined, color: T.inkSoft)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(d.kind, style: T.body(15, w: FontWeight.w800)),
                  Text(d.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(13, color: T.inkSoft)),
                ]),
              ),
              IconButton(onPressed: () => setState(() => docs.remove(d)), icon: const Icon(Icons.delete_outline_rounded, color: T.danger)),
            ]),
          ),
      ],
    ]);
  }

  Widget _consent() => _wrap([
        Text('Consent', style: T.display(isPhone(context) ? 26 : 32)),
        const SizedBox(height: 6),
        Text('Read this to the patient, then give them the screen to sign.', style: T.body(15.5, color: T.inkSoft)),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: T.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.verified_user_outlined, color: T.teal),
              const SizedBox(width: 10),
              Text('Treatment consent', style: T.body(17, w: FontWeight.w800)),
            ]),
            const SizedBox(height: 12),
            Text(consentText, style: T.body(16, color: T.ink, w: FontWeight.w500, height: 1.6)),
            const SizedBox(height: 14),
            Text('Patient: ${name.text}  ·  ${phone.text}', style: T.body(14, color: T.inkSoft, w: FontWeight.w700)),
          ]),
        ),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: Text('Patient signature', style: T.body(14, color: T.inkSoft, w: FontWeight.w700))),
          TextButton.icon(
            onPressed: sig.clear,
            icon: const Icon(Icons.refresh_rounded, color: T.inkSoft, size: 18),
            label: Text('Clear', style: T.body(14, color: T.inkSoft, w: FontWeight.w600)),
          ),
        ]),
        const SizedBox(height: 6),
        SignaturePad(controller: sig, height: isPhone(context) ? 200 : 240),
      ]);

  Widget _footer() {
    final can = switch (step) { 0 => detailsOk, 1 => true, _ => !sig.isEmpty };
    final label = switch (step) { 0 => 'Next: papers', 1 => docs.isEmpty ? 'Skip, go to consent' : 'Next: consent', _ => 'Save patient' };
    return Container(
      padding: EdgeInsets.fromLTRB(isPhone(context) ? 18 : 28, 14, isPhone(context) ? 18 : 28, 18),
      decoration: const BoxDecoration(color: T.bg, border: Border(top: BorderSide(color: T.line))),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Row(children: [
            if (step > 0) ...[
              Btn('Back', icon: Icons.arrow_back_rounded, kind: BtnKind.ghost, big: true, onTap: () => setState(() => step--)),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Btn(label,
                  icon: step == 2 ? Icons.check_rounded : Icons.arrow_forward_rounded,
                  kind: step == 2 ? BtnKind.coral : BtnKind.teal,
                  big: true,
                  expand: true,
                  onTap: can ? () => step == 2 ? _save() : _next() : null),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _done(Patient p) {
    final s = context.read<Store>();
    return _wrap([
      const SizedBox(height: 30),
      Center(
        child: Container(
          width: 96,
          height: 96,
          decoration: const BoxDecoration(color: T.goodSoft, shape: BoxShape.circle),
          child: const Icon(Icons.check_rounded, size: 52, color: T.good),
        ),
      ),
      const SizedBox(height: 20),
      Text('${p.name} is saved', textAlign: TextAlign.center, style: T.display(32)),
      const SizedBox(height: 8),
      Text('Patient no. ${p.code}  ·  consent signed', textAlign: TextAlign.center, style: T.body(16, color: T.inkSoft)),
      const SizedBox(height: 34),
      Btn('Send to waiting now', icon: Icons.chair_alt_outlined, kind: BtnKind.coral, big: true, expand: true, onTap: () {
        final a = s.walkIn(p.id);
        Navigator.pop(context);
        toast(context, '${p.name.split(' ').first} is waiting · token ${a.token}');
      }),
      const SizedBox(height: 12),
      Btn('Book a visit for later', icon: Icons.event_available_rounded, kind: BtnKind.soft, big: true, expand: true, onTap: () {
        Navigator.pop(context);
        openBooking(context, patient: p);
      }),
      const SizedBox(height: 12),
      Btn('Open patient record', icon: Icons.folder_open_rounded, kind: BtnKind.ghost, big: true, expand: true, onTap: () {
        Navigator.pop(context);
        openPatient(context, p);
      }),
    ]);
  }
}

class _Steps extends StatelessWidget {
  final int step;
  const _Steps({required this.step});
  @override
  Widget build(BuildContext context) {
    const labels = ['Details', 'Papers', 'Consent'];
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < 3; i++) ...[
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: i == step ? T.teal : (i < step ? T.tealSoft : T.sunk),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(children: [
            i < step
                ? const Icon(Icons.check_rounded, size: 16, color: T.teal)
                : Text('${i + 1}', style: T.num(14, color: i == step ? Colors.white : T.inkSoft)),
            const SizedBox(width: 6),
            Text(labels[i], style: T.body(13.5, color: i == step ? Colors.white : (i < step ? T.teal : T.inkSoft), w: FontWeight.w700)),
          ]),
        ),
        if (i < 2) Container(width: 14, height: 2, margin: const EdgeInsets.symmetric(horizontal: 4), color: T.line),
      ],
    ]);
  }
}
