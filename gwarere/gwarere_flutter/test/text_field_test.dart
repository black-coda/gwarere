import 'package:flutter_test/flutter_test.dart';
import 'package:gwarere/core/theme.dart';
import 'package:gwarere/ui/g_text_field.dart';
import 'package:material_ui/material_ui.dart';

Finder _glyph(String char) => find.byWidgetPredicate(
  (widget) => widget is Text && widget.data == char,
);

double _opacity(WidgetTester tester, Finder glyph) => tester
    .widget<Opacity>(
      find.ancestor(of: glyph, matching: find.byType(Opacity)).first,
    )
    .opacity;

/// Ancestors closest-first: the scale sits inside the translation.
double _dy(WidgetTester tester, Finder glyph) => tester
    .widget<Transform>(
      find.ancestor(of: glyph, matching: find.byType(Transform)).at(1),
    )
    .transform
    .getTranslation()
    .y;

double _scale(WidgetTester tester, Finder glyph) => tester
    .widget<Transform>(
      find.ancestor(of: glyph, matching: find.byType(Transform)).first,
    )
    .transform
    .entry(0, 0);

Future<void> _pumpField(
  WidgetTester tester,
  TextEditingController controller, {
  bool reduceMotion = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: gwarereLight(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(disableAnimations: reduceMotion),
        child: child!,
      ),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: GTextField(label: 'Your name', controller: controller),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('a typed character springs in from below and settles', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await _pumpField(tester, controller);

    await tester.enterText(find.byType(TextField), 'A');
    await tester.pump();

    // Born: invisible, small and low, its slot already reserved.
    final glyph = _glyph('A');
    expect(glyph, findsOneWidget);
    expect(_opacity(tester, glyph), 0);
    expect(_scale(tester, glyph), lessThan(1));
    expect(_dy(tester, glyph), greaterThan(0));

    // On the way up: fading in.
    await tester.pump(const Duration(milliseconds: 40));
    expect(_opacity(tester, glyph), inExclusiveRange(0, 1));

    // Settled: full size, full strength, back on the line.
    await tester.pump(const Duration(milliseconds: 600));
    expect(_opacity(tester, glyph), 1);
    expect(_scale(tester, glyph), closeTo(1, 0.001));
    expect(_dy(tester, glyph), closeTo(0, 0.001));
  });

  testWidgets('earlier characters keep their place when another is typed', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await _pumpField(tester, controller);

    await tester.enterText(find.byType(TextField), 'A');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.enterText(find.byType(TextField), 'AB');
    await tester.pump();

    // The first letter was already settled and does not pop again.
    expect(_opacity(tester, _glyph('A')), 1);
    expect(_dy(tester, _glyph('A')), closeTo(0, 0.001));
    // The new one does.
    expect(_opacity(tester, _glyph('B')), 0);
    expect(_dy(tester, _glyph('B')), greaterThan(0));
  });

  testWidgets('reduced motion shows typed characters settled at once', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await _pumpField(tester, controller, reduceMotion: true);

    await tester.enterText(find.byType(TextField), 'A');
    await tester.pump();

    final glyph = _glyph('A');
    expect(glyph, findsOneWidget);
    expect(_opacity(tester, glyph), 1);
    expect(_scale(tester, glyph), closeTo(1, 0.001));
    expect(_dy(tester, glyph), closeTo(0, 0.001));
  });
}
