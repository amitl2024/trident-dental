import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/store.dart';
import '../theme/tokens.dart';
import '../widgets/ui.dart';
import 'calendar.dart';
import 'login.dart';
import 'money.dart';
import 'patients.dart';
import 'reports.dart';
import 'today.dart';

class _Dest {
  final String label;
  final IconData icon;
  final String group;
  final Widget Function() page;
  const _Dest(this.label, this.icon, this.group, this.page);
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
        _Dest('Today', Icons.space_dashboard_outlined, 'Clinic', () => const TodayScreen()),
        _Dest('Patients', Icons.people_outline_rounded, 'Clinic', () => const PatientsScreen()),
        _Dest('Calendar', Icons.calendar_today_outlined, 'Clinic', () => const CalendarScreen()),
        _Dest(doctor ? 'Money' : 'Billing', Icons.receipt_long_outlined, 'Finance', () => const MoneyScreen()),
        if (doctor) _Dest('Reports', Icons.bar_chart_rounded, 'Finance', () => const ReportsScreen()),
      ];

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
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
      child: KeyedSubtree(key: ValueKey('$index-${s.branchFilter}'), child: dests[index].page()),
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
    final branch = me.branchId == null ? null : s.branch(me.branchId!);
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
                const TridentMark(size: 28),
                if (wide) ...[const SizedBox(width: 10), Text('Trident', style: T.body(16, w: FontWeight.w600))],
              ]),
            ),
            if (wide) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: T.bg, borderRadius: BorderRadius.circular(10), border: Border.all(color: T.line)),
                child: Row(children: [
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: branch?.color ?? T.teal, shape: BoxShape.circle)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Trident Dental Clinic', style: T.body(13, w: FontWeight.w600)),
                      Text(branch == null ? 'All 3 branches' : '${branch.name} · ${branch.area}', style: T.body(12, color: T.inkFaint)),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 24),
            ] else
              const SizedBox(height: 8),
            ...rows,
            const Spacer(),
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
                      child: Text(me.isDoctor ? 'DP' : branch!.name.substring(0, 2), style: T.body(13, color: T.inkSoft, w: FontWeight.w600)),
                    ),
                    if (wide) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(me.isDoctor ? me.name : '${branch!.name} reception', maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(13.5, w: FontWeight.w600)),
                          Text(me.isDoctor ? 'Doctor · admin' : 'Front desk', style: T.body(12, color: T.inkFaint)),
                        ]),
                      ),
                      const Tooltip(message: 'Log out', child: Icon(Icons.logout_rounded, size: 18, color: T.inkFaint)),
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
          padding: EdgeInsets.symmetric(horizontal: widget.wide ? 14 : 0),
          decoration: BoxDecoration(
            color: on ? T.teal : (hover ? T.sunk : Colors.transparent),
            borderRadius: BorderRadius.circular(12),
            boxShadow: on ? const [BoxShadow(color: Color(0x29005F59), blurRadius: 12, offset: Offset(0, 4))] : null,
          ),
          child: widget.wide
              ? Row(children: [
                  Icon(widget.d.icon, size: 19, color: on ? Colors.white : T.inkSoft),
                  const SizedBox(width: 12),
                  Text(widget.d.label, style: T.body(14.5, color: on ? Colors.white : T.inkSoft, w: on ? FontWeight.w700 : FontWeight.w500)),
                ])
              : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(widget.d.icon, size: 20, color: on ? Colors.white : T.inkSoft),
                  const SizedBox(height: 4),
                  Text(widget.d.label, style: T.body(11.5, color: on ? Colors.white : T.inkSoft, w: on ? FontWeight.w700 : FontWeight.w500)),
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
                      height: 30,
                      decoration: BoxDecoration(color: i == index ? T.tealSoft : Colors.transparent, borderRadius: BorderRadius.circular(999)),
                      child: Icon(dests[i].icon, size: 20, color: i == index ? T.teal : T.inkFaint),
                    ),
                    const SizedBox(height: 4),
                    Text(dests[i].label, style: T.body(11.5, color: i == index ? T.teal : T.inkFaint, w: i == index ? FontWeight.w700 : FontWeight.w500)),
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
class TridentMark extends StatelessWidget {
  final double size;
  const TridentMark({super.key, this.size = 28});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: T.teal, borderRadius: BorderRadius.circular(size * 0.28)),
        child: CustomPaint(painter: ToothPainter(color: Colors.white)),
      );
}

void _confirmLogout(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text('Log out', style: T.body(18, w: FontWeight.w600)),
      content: Text('You will need your PIN to sign in again.', style: T.body(14.5, color: T.inkSoft)),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      actions: [
        Btn('Cancel', kind: BtnKind.ghost, onTap: () => Navigator.pop(c, false)),
        Btn('Log out', kind: BtnKind.teal, onTap: () => Navigator.pop(c, true)),
      ],
    ),
  );
  if (ok == true && context.mounted) context.read<Store>().logout();
}

void logoutFromPhone(BuildContext context) => _confirmLogout(context);

/// Doctor's branch switcher, a segmented control. Hidden for reception.
class BranchBar extends StatelessWidget {
  const BranchBar({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    if (!s.me!.isDoctor) return const SizedBox.shrink();
    final ids = <String?>[null, ...s.branches.map((b) => b.id)];
    final labels = ['All', ...s.branches.map((b) => b.name)];
    final bar = Segmented(labels: labels, index: ids.indexOf(s.branchFilter), onTap: (i) => s.setBranchFilter(ids[i]));
    if (isPhone(context)) return bar;
    return Align(alignment: Alignment.centerLeft, child: SizedBox(width: 440, child: bar));
  }
}
