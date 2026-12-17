import 'package:animated_size_and_fade/animated_size_and_fade.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const Duration _duration = Duration(milliseconds: 500);

Future<void> _pump(WidgetTester tester, String? label) {
  return tester.pumpWidget(
    MaterialApp(
      home: Row(
        children: [
          AnimatedWidthAndFade(
            fadeDuration: _duration,
            sizeDuration: _duration,
            child: label == null
                ? null
                : SizedBox(
                    key: ValueKey<String>(label),
                    width: 40,
                    height: 20,
                    child: Text(label),
                  ),
          ),
        ],
      ),
    ),
  );
}

void main() {
  testWidgets('fades every child out when the child changes twice in a row', (
    WidgetTester tester,
  ) async {
    await _pump(tester, 'a');
    await _pump(tester, 'b');
    await tester.pump(const Duration(milliseconds: 100));
    await _pump(tester, 'c');
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('a'), findsOneWidget);
    expect(find.text('b'), findsOneWidget);
    expect(find.text('c'), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.text('a'), findsNothing);
    expect(find.text('b'), findsNothing);
    expect(find.text('c'), findsOneWidget);
  });

  testWidgets('keeps its width while the only child fades out', (
    WidgetTester tester,
  ) async {
    await _pump(tester, 'a');
    await _pump(tester, null);
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('a'), findsOneWidget);
    expect(tester.getSize(find.byType(AnimatedWidthAndFade)).width, 40);

    await tester.pumpAndSettle();

    expect(find.text('a'), findsNothing);
    expect(tester.getSize(find.byType(AnimatedWidthAndFade)).width, 0);
  });
}
