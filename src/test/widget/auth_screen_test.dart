import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kerepekhub/providers/auth_provider.dart';
import 'package:kerepekhub/repositories/auth_repository.dart';
import 'package:kerepekhub/screens/auth/auth_screen.dart';
import 'package:provider/provider.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<void> signUpCustomer({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String password,
  }) async {}

  @override
  Future<String> signInAndGetRole({
    required String email,
    required String password,
  }) async => 'customer';

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async {}
}

void main() {
  testWidgets('rejects passwords shorter than 6 characters on Register', (
    tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(repository: _FakeAuthRepository()),
        child: const MaterialApp(home: AuthScreen(initialIsRegister: true)),
      ),
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'Damia');
    await tester.enterText(find.byType(TextFormField).at(1), 'Faizal');
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'damia@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(3), '012-3456789');
    await tester.enterText(find.byType(TextFormField).at(4), '12345');
    await tester.enterText(find.byType(TextFormField).at(5), '12345');

    final Finder createAccount = find.text('Create Account');
    await tester.scrollUntilVisible(
      createAccount,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(createAccount);
    await tester.pump();

    expect(
      find.text('Password must contain at least 6 characters'),
      findsOneWidget,
    );
  });
}
