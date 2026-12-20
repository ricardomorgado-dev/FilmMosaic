import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:filmmosaic_flutter/screens/login_screen.dart';
import 'package:filmmosaic_flutter/services/api_client.dart';
import 'package:filmmosaic_flutter/services/auth_service.dart';

void main() {
  testWidgets('Login starts empty and validates required credentials', (tester) async {
    final auth = AuthService(ApiClient());
    addTearDown(auth.dispose);
    await tester.pumpWidget(MaterialApp(home: LoginScreen(authService: auth)));
    final fields = tester.widgetList<TextFormField>(find.byType(TextFormField));
    expect(fields, hasLength(2));
    expect(fields.every((field) => field.controller!.text.isEmpty), isTrue);
    final submit = find.widgetWithText(FilledButton, 'Sign in');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();
    expect(find.text('Email is required.'), findsOneWidget);
    expect(find.text('Password is required.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
