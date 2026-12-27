import 'package:flutter_test/flutter_test.dart';
import 'package:gwarere/core/theme.dart';
import 'package:gwarere/core/wobbo_localizations.dart';
import 'package:gwarere/features/session/view/session_gate.dart';
import 'package:gwarere/ui/game_character.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

Future<void> _pump(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: gwarereLight(),
      localizationsDelegates: wobboLocalizationsDelegates,
      home: const NameReveal(),
    ),
  );
}

void main() {
  setUpAll(loadGameCharacters);

  for (final size in const [Size(360, 640), Size(800, 600), Size(800, 1400)]) {
    testWidgets('scene at ${size.width}x${size.height}', (tester) async {
      await _pump(tester, size);

      var worst = 0.0;
      var worstAt = Duration.zero;
      for (var ms = 0; ms <= 3800; ms += 50) {
        await tester.pump(const Duration(milliseconds: 50));
        for (final f in find.byType(GameCharacter).evaluate()) {
          final r = tester.getRect(find.byWidget(f.widget));
          final out = [
            -r.left,
            r.right - size.width,
            -r.top,
            r.bottom - size.height,
          ].reduce((a, b) => a > b ? a : b);
          if (out > worst) {
            worst = out;
            worstAt = Duration(milliseconds: ms);
          }
        }
      }
      // ignore: avoid_print
      print(
        'SIZE ${size.width}x${size.height} -> worst mascot overflow '
        '${worst.toStringAsFixed(1)} px at $worstAt; '
        'exception ${tester.takeException()}',
      );
      expect(tester.takeException(), isNull);
    });
  }
}
