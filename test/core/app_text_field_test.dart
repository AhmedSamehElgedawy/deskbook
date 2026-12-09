import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/widgets/app_widgets.dart';

void main() {
  arabicTests();
  testWidgets('tapping an AppTextField focuses it and opens the keyboard', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: AppTextField(
              controller: controller,
              decoration: const InputDecoration(hintText: 'Email'),
            ),
          ),
        ),
      ),
    );
    expect(tester.testTextInput.isVisible, isFalse);

    await tester.tap(find.byType(AppTextField));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.enterText(find.byType(AppTextField), 'a@b.c');
    expect(controller.text, 'a@b.c');
  });

  testWidgets('a label is shown above the box, not floating on its border', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: AppTextField(label: 'Capacity')),
      ),
    );
    expect(find.text('Capacity'), findsOneWidget);
    final label = tester.getBottomLeft(find.text('Capacity'));
    final box = tester.getTopLeft(find.byType(TextField));
    expect(label.dy, lessThanOrEqualTo(box.dy));
  });
}

void arabicTests() {
  group('Arabic text', () {
    test('detectTextDirection reads the first letter', () {
      expect(detectTextDirection(''), isNull);
      expect(detectTextDirection('123'), isNull);
      expect(detectTextDirection('Cairo'), TextDirection.ltr);
      expect(detectTextDirection('\u0627\u0644\u062f\u0642\u064a'), TextDirection.rtl);
      expect(detectTextDirection('5 \u0627\u0644\u062f\u0642\u064a'), TextDirection.rtl);
    });

    testWidgets('an AppTextField accepts Arabic and turns right to left', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: AppTextField(controller: controller)),
        ),
      );
      await tester.enterText(
        find.byType(AppTextField),
        '\u0627\u0644\u0645\u0647\u0646\u062f\u0633\u064a\u0646',
      );
      await tester.pump();
      expect(controller.text, '\u0627\u0644\u0645\u0647\u0646\u062f\u0633\u064a\u0646');
      expect(
        tester.widget<TextField>(find.byType(TextField)).textDirection,
        TextDirection.rtl,
      );
    });

    testWidgets('an email field stays left to right', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppTextField(keyboardType: TextInputType.emailAddress),
          ),
        ),
      );
      await tester.enterText(find.byType(AppTextField), '\u0627\u0628\u062c');
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField)).textDirection,
        isNull,
      );
    });
  });
}
