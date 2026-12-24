import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:trident_dental/data/lang.dart';
import 'package:trident_dental/data/store.dart';
import 'package:trident_dental/widgets/lang_fade.dart';

void main() {
  tearDown(() => currentLang = Lang.en);

  Future<Store> open(WidgetTester t, {bool still = false}) async {
    final s = Store();
    await t.pumpWidget(ChangeNotifierProvider.value(
      value: s,
      child: MaterialApp(
        builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(disableAnimations: still), child: LangFade(child: child!)),
        home: Builder(builder: (c) => Text(c.watch<Store>().lang.name)),
      ),
    ));
    return s;
  }

  testWidgets('old screen fades out over the new language, also when switched quickly', (t) async {
    final s = await open(t);
    s.setLang(Lang.mr);
    await t.pump();
    expect(find.text('mr'), findsOneWidget);
    expect(find.byType(RawImage), findsOneWidget);
    await t.pump(const Duration(milliseconds: 150));
    s.setLang(Lang.hi);
    await t.pump();
    expect(find.byType(RawImage), findsOneWidget);
    await t.pumpAndSettle();
    expect(find.text('hi'), findsOneWidget);
    expect(find.byType(RawImage), findsNothing);
  });

  testWidgets('no fade when the phone asks for less motion', (t) async {
    final s = await open(t, still: true);
    s.setLang(Lang.hi);
    await t.pump();
    expect(find.byType(RawImage), findsNothing);
    expect(find.text('hi'), findsOneWidget);
  });
}
