import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uas/main.dart';
import 'package:uas/viewmodel/user_auth_store.dart';

void main() {
  testWidgets('MOVIEVERSE displays main page', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await UserAuthStore.instance.init();
    await tester.pumpWidget(const MovieVerseApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('MOVIEVERSE'), findsWidgets);
  });
}
