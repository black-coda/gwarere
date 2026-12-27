import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gwarere/core/theme.dart';
import 'package:gwarere/ui/room_code.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: gwarereLight(),
    home: Scaffold(
      body: Center(child: SizedBox(width: 360, child: child)),
    ),
  );
}

void main() {
  testWidgets('copies the code, confirms Copied, then goes back', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await tester.pumpWidget(_wrap(const RoomCode(code: 'ABCD')));
    expect(find.text('ABCD'), findsOneWidget);
    expect(find.text('ROOM CODE'), findsOneWidget);

    await tester.tap(find.text('Copy code'));
    await tester.pump();

    expect(find.text('Copied'), findsOneWidget);
    final copyCall = calls.singleWhere(
      (call) => call.method == 'Clipboard.setData',
    );
    expect((copyCall.arguments as Map)['text'], 'ABCD');

    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Copy code'), findsOneWidget);
    expect(find.text('Copied'), findsNothing);
  });

  testWidgets('shares the code through the share callback', (tester) async {
    String? sharedCode;
    await tester.pumpWidget(
      _wrap(
        RoomCode(
          code: 'KLMN',
          onShare: (code) async => sharedCode = code,
        ),
      ),
    );

    await tester.tap(find.text('Share'));
    await tester.pump();

    expect(sharedCode, 'KLMN');
    expect(RoomCode.shareText('KLMN'), contains('KLMN'));
    expect(RoomCode.shareText('KLMN'), contains('Gwaréré'));
  });

  testWidgets('tells the player what to do when sharing fails', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        RoomCode(
          code: 'KLMN',
          onShare: (code) async => throw Exception('no share sheet'),
        ),
      ),
    );

    await tester.tap(find.text('Share'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));

    expect(
      find.text('Could not share. Copy the code instead.'),
      findsOneWidget,
    );
  });
}
