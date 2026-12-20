import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:prewev/main.dart';

/// Step B1 check: the app opens on the "আজ" tab, shows all 5 tabs,
/// and tapping a tab opens that tab's screen.
void main() {
  testWidgets('App opens with 5 tabs and switches tabs', (WidgetTester tester) async {
    await tester.pumpWidget(const PrewevApp());
    await tester.pumpAndSettle();

    // All 5 tab labels are visible in the bottom navigation.
    expect(find.byType(NavigationBar), findsOneWidget);
    for (final label in ['আজ', 'পরিবার', 'রেকর্ড', 'সতর্কতা', 'আরও']) {
      expect(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)), findsOneWidget);
    }

    // The Today tab is open first.
    expect(find.text('আজকের ওষুধ, পরবর্তী টিকা আর আবহাওয়া এখানে দেখা যাবে।'), findsOneWidget);

    // Tap "পরিবার" and its screen becomes visible.
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('পরিবার')));
    await tester.pumpAndSettle();
    expect(find.text('পরিবারের সদস্য, স্বাস্থ্য প্রোফাইল আর চিকিৎসা ইতিহাস এখানে থাকবে।'), findsOneWidget);
  });
}
