import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/features/entry/celebration.dart';

void main() {
  testWidgets('نشان ثبت و جمله ۳۰تایی، بعدش خودش می‌ره', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (c) {
        context = c;
        return const Scaffold();
      }),
    ));
    for (final entry in {29: 'ثبت شد', 30: milestoneText, 60: milestoneText}.entries) {
      showSavedMark(Overlay.of(context), total: entry.key);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text(entry.value), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsNothing);
    }
  });
}
