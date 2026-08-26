import 'package:flutter_test/flutter_test.dart';
import 'package:fitmagic_app/main.dart';

void main() {
  testWidgets('App loads shell with 4 tabs', (WidgetTester tester) async {
    await tester.pumpWidget(const FitMagicApp());
    expect(find.text('試裝'), findsWidgets);
    expect(find.text('衣櫃'), findsWidgets);
    expect(find.text('商城'), findsWidgets);
    expect(find.text('日記'), findsWidgets);
  });
}
