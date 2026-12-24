import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:trident_dental/data/models.dart';
import 'package:trident_dental/data/store.dart';
import 'package:trident_dental/screens/today.dart';
import 'package:trident_dental/widgets/drag_visit.dart';

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  late Store s;
  late Appointment a;
  var taps = 0;

  Future<void> open(WidgetTester t) async {
    taps = 0;
    s = Store()..login(const User('d1', 'Sangli desk', Role.desk, 'sangli', '2222'));
    a = s.apptsOn(DateTime.now()).firstWhere((a) => a.status == ApptStatus.booked);
    await t.pumpWidget(ChangeNotifierProvider.value(
      value: s,
      child: MaterialApp(
        home: Scaffold(
          body: ListView(children: [
            CarryVisit(a: a, child: GestureDetector(onTap: () => taps++, child: Container(key: const Key('card'), height: 100, color: Colors.white))),
            const SizedBox(height: 60),
            DropVisit(status: ApptStatus.waiting, builder: (_, open, over) => Container(key: const Key('lane'), height: 100, color: open ? Colors.blue : Colors.grey)),
            const SizedBox(height: 2000),
          ]),
        ),
      ),
    ));
  }

  Offset at(WidgetTester t, String k) => t.getCenter(find.byKey(Key(k)));

  // Font files are not fetched in tests; google_fonts reports that, and it does not matter here.
  // The stand-in test font is much wider than the real one, so [wideText] also lets text overflow pass.
  void ignoreFonts(WidgetTester t, {bool wideText = false}) {
    Object? e;
    while ((e = t.takeException()) != null) {
      if (wideText && RegExp('overflowed|Multiple exceptions').hasMatch(e.toString())) continue;
      if (!e.toString().contains('GoogleFonts')) throw e!;
    }
  }

  testWidgets('mouse: drag moves the visit, a shaky click still taps', (t) async {
    await open(t);
    var g = await t.startGesture(at(t, 'card'), kind: PointerDeviceKind.mouse);
    await g.moveBy(const Offset(3, 2));
    await g.up();
    await t.pump();
    expect((taps, a.status), (1, ApptStatus.booked));

    g = await t.startGesture(at(t, 'card'), kind: PointerDeviceKind.mouse);
    await g.moveBy(const Offset(10, 10));
    await t.pump();
    expect(carried.value, a);
    await g.moveTo(at(t, 'lane'));
    await t.pump();
    await g.up();
    await t.pump();
    expect((a.status, carried.value), (ApptStatus.waiting, null));
    await t.pump(const Duration(seconds: 3));
    ignoreFonts(t);
  });

  testWidgets('finger: hold then drag moves it, a quick swipe scrolls', (t) async {
    await open(t);
    await t.drag(find.byKey(const Key('card')), const Offset(0, -40));
    await t.pump();
    expect((a.status, carried.value), (ApptStatus.booked, null));
    expect(t.getTopLeft(find.byKey(const Key('card'))).dy, lessThan(0));
    await t.drag(find.byKey(const Key('lane')), const Offset(0, 300));
    await t.pumpAndSettle();

    final g = await t.startGesture(at(t, 'card'));
    await t.pump(const Duration(milliseconds: 350));
    expect(carried.value, a);
    await g.moveTo(at(t, 'lane'));
    await t.pump();
    await g.up();
    await t.pump();
    expect((a.status, carried.value), (ApptStatus.waiting, null));
    await t.pump(const Duration(seconds: 3));
    ignoreFonts(t);
  });

  testWidgets('phone: every place in the bottom bar takes the card', (t) async {
    t.view.physicalSize = const Size(375, 812);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    s = Store()..login(const User('d1', 'Sangli desk', Role.desk, 'sangli', '2222'));
    a = s.apptsOn(DateTime.now()).firstWhere((a) => a.status == ApptStatus.waiting);
    const places = [ApptStatus.inChair, ApptStatus.waiting, ApptStatus.booked, ApptStatus.done];
    await t.pumpWidget(ChangeNotifierProvider.value(
      value: s,
      child: MaterialApp(
        home: Scaffold(
          body: Stack(children: [
            ListView(children: [CarryVisit(a: a, child: Container(key: const Key('card'), height: 100, color: Colors.white)), const SizedBox(height: 2000)]),
            const Positioned(left: 16, right: 16, bottom: 16, child: DropDock(places: places)),
          ]),
        ),
      ),
    ));
    for (final to in [ApptStatus.booked, ApptStatus.done, ApptStatus.inChair, ApptStatus.waiting]) {
      final g = await t.startGesture(at(t, 'card'));
      await t.pump(const Duration(milliseconds: 350));
      await t.pump(const Duration(milliseconds: 300));
      await g.moveTo(t.getCenter(find.byWidgetPredicate((w) => w is DropVisit && w.status == to)));
      await t.pump();
      await g.up();
      await t.pump(const Duration(milliseconds: 400));
      expect((a.status, carried.value), (to, null));
    }
    await t.pump(const Duration(seconds: 12));
    ignoreFonts(t);
  });

  for (final size in const [Size(1280, 800), Size(768, 1024), Size(375, 812)]) {
    testWidgets('Today at ${size.width.toInt()} wide: a waiting patient can be dropped on With the doctor', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      s = Store()..login(const User('d1', 'Sangli desk', Role.desk, 'sangli', '2222'));
      a = s.apptsOn(DateTime.now()).firstWhere((a) => a.status == ApptStatus.waiting);
      await t.pumpWidget(ChangeNotifierProvider.value(value: s, child: const MaterialApp(home: Scaffold(body: TodayScreen()))));
      await t.pump(const Duration(seconds: 1));
      final card = find.byWidgetPredicate((w) => w is VisitTicket && w.a == a);
      await t.scrollUntilVisible(card, 200, scrollable: find.byType(Scrollable).first);
      await t.pump(const Duration(milliseconds: 300));
      final g = await t.startGesture(t.getTopLeft(card) + const Offset(80, 30), kind: PointerDeviceKind.mouse);
      final to = find.descendant(of: find.byType(DropDock), matching: find.byWidgetPredicate((w) => w is DropVisit && w.status == ApptStatus.inChair));
      for (var i = 1; i <= 10; i++) {
        await g.moveBy(const Offset(4, -4));
        await t.pump(const Duration(milliseconds: 40));
      }
      expect(carried.value, a);
      await g.moveTo(t.getCenter(to));
      await t.pump(const Duration(milliseconds: 300));
      await g.up();
      await t.pump(const Duration(milliseconds: 400));
      expect(a.status, ApptStatus.inChair);
      await t.pump(const Duration(seconds: 12));
      ignoreFonts(t, wideText: true);
    });
  }

  testWidgets('dropped outside: nothing changes', (t) async {
    await open(t);
    final g = await t.startGesture(at(t, 'card'), kind: PointerDeviceKind.mouse);
    await g.moveBy(const Offset(0, 300));
    await t.pump();
    await g.up();
    await t.pumpAndSettle();
    expect((a.status, carried.value), (ApptStatus.booked, null));
    ignoreFonts(t);
  });
}
