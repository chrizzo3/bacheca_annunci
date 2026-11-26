import 'package:flutter_test/flutter_test.dart';
import 'package:bacheca_annunci/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('App starts and displays title', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const BachecaAnnunciApp());
    expect(find.text('Bacheca Lavoro'), findsOneWidget);
  });
}
