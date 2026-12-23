import 'package:flutter_test/flutter_test.dart';
import 'package:kerepekhub/main.dart';
import 'package:kerepekhub/providers/auth_provider.dart';
import 'package:kerepekhub/repositories/auth_repository.dart';
import 'package:provider/provider.dart';

class _TestAuthRepository implements AuthRepository {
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
  testWidgets('App boots to AuthScreen with KerepekHub branding', (
    tester,
  ) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider(repository: _TestAuthRepository()),
          ),
        ],
        child: const KerepekHubApp(),
      ),
    );
    await tester.pump();

    expect(find.text('Login'), findsAtLeastNWidgets(1));
  });
}
