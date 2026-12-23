import 'package:flutter/material.dart' hide Text;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../data/catalog.dart';
import '../data/lang.dart';
import '../data/store.dart';
import '../theme/tokens.dart';
import '../widgets/dental.dart';
import '../widgets/ui.dart';
import 'calendar.dart';
import 'doctor_today.dart';
import 'money.dart';
import 'patients.dart';
import 'reports.dart';
import 'today.dart';

class _Dest {
  final String label;
  final IconData icon, filled;
  final String group;
  final Widget Function() page;
  const _Dest(this.label, this.icon, this.filled, this.group, this.page);
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => ShellState();
}

class ShellState extends State<Shell> {
  int index = 0;

  static ShellState? of(BuildContext c) => c.findAncestorStateOfType<ShellState>();
  void go(int i) => setState(() => index = i);

  List<_Dest> _dests(bool doctor) => [
        _Dest('Today', Icons.home_outlined, Icons.home_rounded, 'Clinic', () => doctor ? const DoctorToday() : const TodayScreen()),
        _Dest('Patients', Icons.people_outline_rounded, Icons.people_rounded, 'Clinic', () => const PatientsScreen()),
        _Dest('Calendar', Icons.calendar_month_outlined, Icons.calendar_month_rounded, 'Clinic', () => const CalendarScreen()),
        _Dest(doctor ? 'Money' : 'Billing', Icons.account_balance_wallet_outlined, Icons.account_balance_wallet_rounded, 'Finance', () => const MoneyScreen()),
        if (doctor) _Dest('Reports', Icons.insert_chart_outlined_rounded, Icons.insert_chart_rounded, 'Finance', () => const ReportsScreen()),
      ];

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    if (s.me!.isDoctor && s.atBranch == null) return const BranchChooser();
    final dests = _dests(s.me!.isDoctor);
    if (index >= dests.length) index = 0;
    final w = MediaQuery.sizeOf(context).width;
    final body = AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      switchInCurve: T.ease,
      transitionBuilder: (c, a) => FadeTransition(
        opacity: a,
        child: SlideTransition(position: Tween(begin: const Offset(0, 0.008), end: Offset.zero).animate(a), child: c),
      ),
      child: KeyedSubtree(key: ValueKey('$index-${s.atBranch}-${s.branchFilter}'), child: dests[index].page()),
    );

    if (w < T.phone) {
      return Scaffold(
        body: SafeArea(bottom: false, child: body),
        bottomNavigationBar: _BottomBar(dests: dests, index: index, onTap: go),
      );
    }
    return Scaffold(
      body: Row(children: [
        _Sidebar(dests: dests, index: index, onTap: go, wide: w >= T.wide),
        Expanded(child: body),
      ]),
    );
  }
}

/// White sidebar, hairline edge, grouped rows. Active row = raised surface + accent icon.
class _Sidebar extends StatelessWidget {
  final List<_Dest> dests;
  final int index;
  final ValueChanged<int> onTap;
  final bool wide;
  const _Sidebar({required this.dests, required this.index, required this.onTap, required this.wide});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final me = s.me!;
    final branch = s.branch(s.workingBranch);
    final rows = <Widget>[];
    String? group;
    for (var i = 0; i < dests.length; i++) {
      if (wide && dests[i].group != group) {
        group = dests[i].group;
        rows.add(Padding(
          padding: EdgeInsets.fromLTRB(12, rows.isEmpty ? 0 : 24, 12, 8),
          child: Text(group, style: T.body(12, color: T.inkFaint)),
        ));
      }
      rows.add(_NavRow(d: dests[i], on: i == index, wide: wide, onTap: () => onTap(i)));
    }
    return Container(
      width: wide ? 248 : 84,
      decoration: const BoxDecoration(color: T.surface, border: Border(right: BorderSide(color: T.line))),
      child: SafeArea(
        right: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: wide ? 12 : 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              height: 68,
              child: Row(mainAxisAlignment: wide ? MainAxisAlignment.start : MainAxisAlignment.center, children: [
                if (wide) const SizedBox(width: 8),
                const ClinicMark(size: 28),
                if (wide) ...[const SizedBox(width: 8), Text(clinicName, style: T.body(16, w: FontWeight.w500))],
              ]),
            ),
            if (wide) ...[
              Press(
                onTap: () => me.isDoctor ? changeBranch(context) : ShellState.of(context)?.go(0),
                child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: T.bg, borderRadius: BorderRadius.circular(10), border: Border.all(color: T.line)),
                child: Row(children: [
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: branch.color, shape: BoxShape.circle)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${branch.name} branch', style: T.body(14, w: FontWeight.w500)),
                      Text(branch.area, style: T.body(12, color: T.inkSoft)),
                    ]),
                  ),
                  if (me.isDoctor) Text('Change', style: T.body(13, color: T.brand, w: FontWeight.w600)),
                ]),
              )),
              const SizedBox(height: 24),
            ] else
              const SizedBox(height: 8),
            ...rows,
            const Spacer(),
            if (wide) const LangButton(wide: true) else const Center(child: LangButton(size: 44)),
            const SizedBox(height: 8),
            Container(height: 1, color: T.line),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Press(
                onTap: () => _confirmLogout(context),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Row(mainAxisAlignment: wide ? MainAxisAlignment.start : MainAxisAlignment.center, children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: T.sunk, borderRadius: BorderRadius.circular(8)),
                      child: Text(me.isDoctor ? 'DP' : branch.name.substring(0, 2), style: T.body(13, color: T.inkSoft, w: FontWeight.w500)),
                    ),
                    if (wide) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(me.isDoctor ? me.name : '${branch.name} reception', maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(14, w: FontWeight.w500)),
                          Text(me.isDoctor ? 'Doctor · admin' : 'Front desk', style: T.body(12, color: T.inkFaint)),
                        ]),
                      ),
                      Tooltip(message: tr('Log out'), child: const Icon(Icons.logout_rounded, size: 18, color: T.inkFaint)),
                    ],
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _NavRow extends StatefulWidget {
  final _Dest d;
  final bool on, wide;
  final VoidCallback onTap;
  const _NavRow({required this.d, required this.on, required this.wide, required this.onTap});
  @override
  State<_NavRow> createState() => _NavRowState();
}

class _NavRowState extends State<_NavRow> {
  bool hover = false;
  @override
  Widget build(BuildContext context) {
    final on = widget.on;
    final row = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() => hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: widget.wide ? 44 : 60,
          margin: const EdgeInsets.only(bottom: 4),
          padding: EdgeInsets.symmetric(horizontal: widget.wide ? 12 : 0),
          decoration: BoxDecoration(
            color: on ? T.brandSoft : (hover ? T.sunk : Colors.transparent),
            borderRadius: BorderRadius.circular(10),
          ),
          child: widget.wide
              ? Row(children: [
                  Icon(on ? widget.d.filled : widget.d.icon, size: 19, color: on ? T.brand : T.inkSoft),
                  const SizedBox(width: 12),
                  Text(widget.d.label, style: T.body(15, color: on ? T.brand : T.inkSoft, w: on ? FontWeight.w600 : FontWeight.w500)),
                ])
              : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(on ? widget.d.filled : widget.d.icon, size: 20, color: on ? T.brand : T.inkSoft),
                  const SizedBox(height: 4),
                  Text(widget.d.label, style: T.body(12, color: on ? T.brand : T.inkSoft, w: on ? FontWeight.w600 : FontWeight.w500)),
                ]),
        ),
      ),
    );
    return row;
  }
}

class _BottomBar extends StatelessWidget {
  final List<_Dest> dests;
  final int index;
  final ValueChanged<int> onTap;
  const _BottomBar({required this.dests, required this.index, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: T.surface, border: Border(top: BorderSide(color: T.line))),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(children: [
            for (var i = 0; i < dests.length; i++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(i),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      curve: T.ease,
                      width: i == index ? 56 : 40,
                      height: 32,
                      decoration: BoxDecoration(color: i == index ? T.brandSoft : Colors.transparent, borderRadius: BorderRadius.circular(999)),
                      child: Icon(i == index ? dests[i].filled : dests[i].icon, size: 23, color: i == index ? T.brand : T.inkFaint),
                    ),
                    const SizedBox(height: 4),
                    Text(dests[i].label, style: T.body(12, color: i == index ? T.brand : T.inkFaint, w: i == index ? FontWeight.w600 : FontWeight.w500)),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// The clinic mark: a flat tooth glyph in the accent.
class ClinicMark extends StatelessWidget {
  final double size;
  const ClinicMark({super.key, this.size = 28});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: T.brand, borderRadius: BorderRadius.circular(size * 0.28)),
        child: CustomPaint(painter: ToothPainter(color: Colors.white)),
      );
}

void _confirmLogout(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text('Log out', style: T.body(18, w: FontWeight.w500)),
      content: Text('You will need your PIN to sign in again', style: T.body(15, color: T.inkSoft)),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      actions: [
        Btn('Cancel', kind: BtnKind.ghost, onTap: () => Navigator.pop(c, false)),
        Btn('Log out', kind: BtnKind.teal, onTap: () => Navigator.pop(c, true)),
      ],
    ),
  );
  if (ok == true && context.mounted) context.read<Store>().logout();
}

/// Changes the language of every screen and of the WhatsApp messages.
class LangButton extends StatelessWidget {
  final double size;
  final bool wide;
  const LangButton({super.key, this.size = 46, this.wide = false});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    return PopupMenuButton<Lang>(
      tooltip: tr('Language'),
      color: T.surface,
      surfaceTintColor: Colors.transparent,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: T.line)),
      onSelected: s.setLang,
      itemBuilder: (_) => [
        for (final e in langNames.entries)
          PopupMenuItem(
            value: e.key,
            height: 48,
            child: Row(children: [
              Expanded(child: Text(e.value, style: T.body(16, color: s.lang == e.key ? T.brand : T.ink, w: s.lang == e.key ? FontWeight.w600 : FontWeight.w400))),
              if (s.lang == e.key) const Icon(Icons.check_rounded, size: 20, color: T.brand),
            ]),
          ),
      ],
      child: wide
          ? SizedBox(
              height: 44,
              child: Row(children: [
                const SizedBox(width: 12),
                const Icon(Icons.translate_rounded, size: 19, color: T.inkSoft),
                const SizedBox(width: 12),
                Expanded(child: Text(langNames[s.lang]!, style: T.body(15, color: T.inkSoft, w: FontWeight.w500))),
                const Icon(Icons.expand_more_rounded, size: 20, color: T.inkFaint),
                const SizedBox(width: 8),
              ]),
            )
          : Container(
              width: size,
              height: size,
              decoration: BoxDecoration(color: T.surface, border: Border.all(color: T.line), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.translate_rounded, size: 19, color: T.inkSoft),
            ),
    );
  }
}

void logoutFromPhone(BuildContext context) => _confirmLogout(context);

/// Which branch the money and report figures are for. Doctor only.
class BranchMenu extends StatelessWidget {
  const BranchMenu({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    if (!s.me!.isDoctor) return const SizedBox.shrink();
    final now = s.branchFilter;
    final options = [('', 'All branches'), for (final b in s.branches) (b.id, b.name)];
    return PopupMenuButton<String>(
      tooltip: 'Choose branch',
      color: T.surface,
      surfaceTintColor: Colors.transparent,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: T.line)),
      onSelected: (id) => s.setBranchFilter(id.isEmpty ? null : id),
      itemBuilder: (_) => [
        for (final (id, name) in options)
          PopupMenuItem(
            value: id,
            height: 48,
            child: Row(children: [
              Expanded(child: Text(name, style: T.body(15, color: (now ?? '') == id ? T.brand : T.ink, w: (now ?? '') == id ? FontWeight.w600 : FontWeight.w400))),
              if ((now ?? '') == id) const Icon(Icons.check_rounded, size: 20, color: T.brand),
            ]),
          ),
      ],
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: T.line)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.storefront_outlined, size: 18, color: T.brand),
          const SizedBox(width: 8),
          Text(now == null ? 'All branches' : s.branch(now).name, style: T.body(15, w: FontWeight.w600)),
          const SizedBox(width: 4),
          const Icon(Icons.expand_more_rounded, size: 20, color: T.inkSoft),
        ]),
      ),
    );
  }
}

/// Month and branch side by side, for Money and Reports.
class PeriodRow extends StatelessWidget {
  final DateTime month;
  final ValueChanged<DateTime> onChange;
  final bool showMonth;
  const PeriodRow({super.key, required this.month, required this.onChange, this.showMonth = true});
  @override
  Widget build(BuildContext context) {
    if (!showMonth) return const Align(alignment: Alignment.centerLeft, widthFactor: 1, child: BranchMenu());
    final now = DateTime.now();
    final phone = isTight(context);
    final wide = isWide(context);
    final step = DateStepper(
      DateFormat(!wide ? 'MMM yyyy' : 'MMMM yyyy').format(month),
      onPrev: () => onChange(DateTime(month.year, month.month - 1)),
      onNext: month.year == now.year && month.month == now.month ? null : () => onChange(DateTime(month.year, month.month + 1)),
    );
    return Row(mainAxisSize: phone ? MainAxisSize.max : MainAxisSize.min, children: [
      phone ? Expanded(child: step) : SizedBox(width: wide ? 232 : 176, child: step),
      const SizedBox(width: 8),
      const BranchMenu(),
    ]);
  }
}
