import 'package:animated_size_and_fade/animated_size_and_fade.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const Duration _duration = Duration(milliseconds: 500);

Widget _row(String id) {
  return SizedBox(
    key: ValueKey<String>(id),
    height: 40,
    child: ListView(
      scrollDirection: Axis.horizontal,
      children: [
        for (int index = 0; index < 30; index++)
          SizedBox(width: 80, child: Text('$id $index')),
      ],
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget? child, {bool show = true}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            AnimatedHeightAndFade.showHide(
              show: show,
              fadeDuration: _duration,
              sizeDuration: _duration,
              child: child,
            ),
          ],
        ),
      ),
    ),
  );
}

double _offsetOf(WidgetTester tester, String id) {
  return tester
      .state<ScrollableState>(
        find.descendant(
          of: find.byKey(ValueKey<String>(id)),
          matching: find.byType(Scrollable),
        ),
      )
      .position
      .pixels;
}

void main() {
  testWidgets('keeps the scroll offset of a child while it fades out', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _row('a'));
    await tester.drag(find.text('a 1'), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(_offsetOf(tester, 'a'), 300);

    await _pump(tester, _row('b'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(_offsetOf(tester, 'a'), 300);
    expect(_offsetOf(tester, 'b'), 0);

    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('a')), findsNothing);
  });

  testWidgets('keeps the scroll offset of a child while it is hidden', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _row('a'));
    await tester.drag(find.text('a 1'), const Offset(-300, 0));
    await tester.pumpAndSettle();

    await _pump(tester, null, show: false);
    await tester.pump(const Duration(milliseconds: 100));

    expect(_offsetOf(tester, 'a'), 300);

    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('a')), findsNothing);
  });

  testWidgets('keeps the state of the child that stays', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _row('a'));
    await _pump(tester, _row('b'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.drag(find.text('b 1'), const Offset(-200, 0));
    await tester.pump();
    expect(_offsetOf(tester, 'b'), 200);

    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('a')), findsNothing);
    expect(_offsetOf(tester, 'b'), 200);
  });

  testWidgets('fades every child out when the child changes twice in a row', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _row('a'));
    await _pump(tester, _row('b'));
    await tester.pump(const Duration(milliseconds: 100));
    await _pump(tester, _row('c'));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byKey(const ValueKey<String>('a')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('b')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('c')), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('a')), findsNothing);
    expect(find.byKey(const ValueKey<String>('b')), findsNothing);
    expect(find.byKey(const ValueKey<String>('c')), findsOneWidget);
  });

  testWidgets('switches between children that carry no key', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: AnimatedHeightAndFade(child: const Text('one'))),
    );
    await tester.pumpWidget(
      MaterialApp(home: AnimatedHeightAndFade(child: const Icon(Icons.add))),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(
      MaterialApp(home: AnimatedHeightAndFade(child: const Placeholder())),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.takeException(), isNull);
    expect(find.text('one'), findsOneWidget);
    expect(find.byType(Icon), findsOneWidget);
    expect(find.byType(Placeholder), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.text('one'), findsNothing);
    expect(find.byType(Icon), findsNothing);
  });

  testWidgets('keeps its size while the only child fades out', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            AnimatedHeightAndFade(
              fadeDuration: _duration,
              sizeDuration: _duration,
              child: const SizedBox(key: ValueKey<String>('box'), height: 40),
            ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            AnimatedHeightAndFade(
              fadeDuration: _duration,
              sizeDuration: _duration,
            ),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.getSize(find.byType(AnimatedHeightAndFade)).height, 40);

    await tester.pumpAndSettle();

    expect(tester.getSize(find.byType(AnimatedHeightAndFade)).height, 0);
  });
}
