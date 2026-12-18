import 'package:animated_size_and_fade/animated_size_and_fade.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const Duration _duration = Duration(milliseconds: 500);

Widget _row(String id, {double height = 40}) {
  return SizedBox(
    key: ValueKey<String>(id),
    height: height,
    child: ListView(
      scrollDirection: Axis.horizontal,
      children: [
        for (int index = 0; index < 30; index++)
          SizedBox(width: 80, child: Text('$id $index')),
      ],
    ),
  );
}

Future<void> _pump(
  WidgetTester tester,
  Widget? child, {
  bool show = true,
  Alignment alignment = Alignment.center,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            AnimatedHeightAndFade.showHide(
              show: show,
              keepsOutgoingChildrenInPlace: true,
              alignment: alignment,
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

Future<void> _pumpByDefault(
  WidgetTester tester,
  Widget child, {
  Alignment alignment = Alignment.center,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            AnimatedHeightAndFade.showHide(
              show: true,
              alignment: alignment,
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

Future<void> _pumpWithoutShowHide(WidgetTester tester, Widget? child) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            AnimatedHeightAndFade(
              keepsOutgoingChildrenInPlace: true,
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

Finder _rowOf(String id) => find.byKey(ValueKey<String>(id));

double _offsetOf(WidgetTester tester, String id) {
  return tester
      .state<ScrollableState>(
        find.descendant(of: _rowOf(id), matching: find.byType(Scrollable)),
      )
      .position
      .pixels;
}

double _opacityOf(WidgetTester tester, String id) {
  return tester
      .widget<FadeTransition>(
        find
            .ancestor(of: _rowOf(id), matching: find.byType(FadeTransition))
            .first,
      )
      .opacity
      .value;
}

Future<void> _scroll(WidgetTester tester, String id, double distance) async {
  await tester.drag(find.text('$id 1'), Offset(-distance, 0));
  await tester.pumpAndSettle();
}

void main() {
  group('with keepsOutgoingChildrenInPlace', () {
    testWidgets('keeps the scroll offset of a child while it fades out', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _row('a'));
      await _scroll(tester, 'a', 300);
      expect(_offsetOf(tester, 'a'), 300);

      await _pump(tester, _row('b'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(_offsetOf(tester, 'a'), 300);
      expect(_offsetOf(tester, 'b'), 0);

      await tester.pumpAndSettle();
      expect(_rowOf('a'), findsNothing);
    });

    testWidgets('keeps the scroll offset of a child while it is hidden', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _row('a'));
      await _scroll(tester, 'a', 300);

      await _pump(tester, null, show: false);
      await tester.pump(const Duration(milliseconds: 100));

      expect(_offsetOf(tester, 'a'), 300);

      await tester.pumpAndSettle();
      expect(_rowOf('a'), findsNothing);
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

      expect(_rowOf('a'), findsNothing);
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

      expect(_opacityOf(tester, 'a'), inExclusiveRange(0, 1));
      expect(_opacityOf(tester, 'b'), inExclusiveRange(0, 1));
      expect(_opacityOf(tester, 'c'), inExclusiveRange(0, 1));

      await tester.pumpAndSettle();

      expect(_rowOf('a'), findsNothing);
      expect(_rowOf('b'), findsNothing);
      expect(_opacityOf(tester, 'c'), 1);
    });

    testWidgets('shows a child again with its state while it fades out', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _row('a'));
      await _scroll(tester, 'a', 300);

      await _pump(tester, null, show: false);
      await tester.pump(const Duration(milliseconds: 100));
      await _pump(tester, _row('a'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
      expect(_rowOf('a'), findsOneWidget);
      expect(_offsetOf(tester, 'a'), 300);

      await tester.pumpAndSettle();

      expect(_opacityOf(tester, 'a'), 1);
    });

    testWidgets('lays out the latest copy of a child hidden twice in a row', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _row('a'));
      await _pump(tester, null, show: false);
      await tester.pump(const Duration(milliseconds: 100));
      await _pump(tester, _row('a'));
      await tester.pump(const Duration(milliseconds: 300));
      final double opacityBeforeHiding = _opacityOf(tester, 'a');

      await _pump(tester, null, show: false);
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(_rowOf('a'), findsOneWidget);
      expect(_opacityOf(tester, 'a'), opacityBeforeHiding);

      await tester.pumpAndSettle();

      expect(_rowOf('a'), findsNothing);
    });

    testWidgets('shows a child with a global key again while it fades out', (
      WidgetTester tester,
    ) async {
      final GlobalKey fieldKey = GlobalKey();
      Widget field() {
        return SizedBox(
          key: const ValueKey<String>('a'),
          height: 40,
          child: Container(key: fieldKey),
        );
      }

      await _pump(tester, field());
      await _pump(tester, null, show: false);
      await tester.pump(const Duration(milliseconds: 100));
      await _pump(tester, field());
      await tester.pump(const Duration(milliseconds: 100));
      await _pump(tester, null, show: false);
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
      expect(find.byKey(fieldKey), findsOneWidget);

      await tester.pumpAndSettle();

      expect(find.byKey(fieldKey), findsNothing);
    });

    testWidgets('replaces a child that carries no key at once', (
      WidgetTester tester,
    ) async {
      await _pumpWithoutShowHide(tester, const Text('one'));
      await _pumpWithoutShowHide(tester, const Icon(Icons.add));
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
      expect(find.text('one'), findsNothing);
      expect(find.byType(Icon), findsOneWidget);
    });

    testWidgets('grows to the new child while the old one keeps its height', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _row('a'));
      await _pump(tester, _row('b', height: 80));
      await tester.pump(const Duration(milliseconds: 250));

      expect(tester.getSize(_rowOf('a')).height, 40);
      expect(
        tester.getSize(find.byType(AnimatedHeightAndFade)).height,
        inExclusiveRange(40, 80),
      );

      await tester.pumpAndSettle();

      expect(tester.getSize(find.byType(AnimatedHeightAndFade)).height, 80);
    });

    testWidgets('lays out the outgoing child where it is laid out by default', (
      WidgetTester tester,
    ) async {
      Widget box(String id, double width, double height) {
        return SizedBox(
          key: ValueKey<String>(id),
          width: width,
          height: height,
        );
      }

      const Alignment alignment = Alignment.bottomRight;
      await _pumpByDefault(tester, box('a', 100, 40), alignment: alignment);
      await _pumpByDefault(tester, box('b', 200, 80), alignment: alignment);
      await tester.pump(const Duration(milliseconds: 250));
      final Rect outgoingRectByDefault = tester.getRect(_rowOf('a'));
      final Rect currentRectByDefault = tester.getRect(_rowOf('b'));
      await tester.pumpWidget(const SizedBox());

      await _pump(tester, box('a', 100, 40), alignment: alignment);
      await _pump(tester, box('b', 200, 80), alignment: alignment);
      await tester.pump(const Duration(milliseconds: 250));

      expect(tester.getRect(_rowOf('a')), outgoingRectByDefault);
      expect(tester.getRect(_rowOf('b')), currentRectByDefault);
      expect(outgoingRectByDefault.width, currentRectByDefault.width);
    });

    testWidgets('keeps its size while the only child fades out', (
      WidgetTester tester,
    ) async {
      await _pumpWithoutShowHide(tester, _row('a'));
      await _pumpWithoutShowHide(tester, null);
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.getSize(find.byType(AnimatedHeightAndFade)).height, 40);

      await _pumpWithoutShowHide(tester, _row('a'));
      await tester.pump(const Duration(milliseconds: 100));
      await _pumpWithoutShowHide(tester, null);
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
      expect(_rowOf('a'), findsOneWidget);

      await tester.pumpAndSettle();

      expect(tester.getSize(find.byType(AnimatedHeightAndFade)).height, 0);
    });
  });

  group('by default', () {
    testWidgets('builds the outgoing child anew for its fade', (
      WidgetTester tester,
    ) async {
      await _pumpByDefault(tester, _row('a'));
      await _scroll(tester, 'a', 300);

      await _pumpByDefault(tester, _row('b'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(_offsetOf(tester, 'a'), 0);
    });

    testWidgets('lays out only the oldest outgoing child', (
      WidgetTester tester,
    ) async {
      await _pumpByDefault(tester, _row('a'));
      await _pumpByDefault(tester, _row('b'));
      await tester.pump(const Duration(milliseconds: 100));
      await _pumpByDefault(tester, _row('c'));
      await tester.pump(const Duration(milliseconds: 50));

      expect(_rowOf('a'), findsOneWidget);
      expect(_rowOf('b'), findsNothing);
      expect(_rowOf('c'), findsOneWidget);
    });
  });
}
