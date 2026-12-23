import 'package:flutter_test/flutter_test.dart';
import 'package:kerepekhub/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeGoTrueClient extends Fake implements GoTrueClient {
  String? lastResetEmail;
  bool signedOut = false;
  String? lastSignUpEmail;

  @override
  Future<AuthResponse> signUp({
    String? email,
    String? phone,
    required String password,
    String? emailRedirectTo,
    Map<String, dynamic>? data,
    String? captchaToken,
    OtpChannel channel = OtpChannel.sms,
  }) async {
    lastSignUpEmail = email;
    return AuthResponse(user: null, session: null);
  }

  @override
  Future<void> resetPasswordForEmail(
    String email, {
    String? captchaToken,
    String? redirectTo,
  }) async {
    lastResetEmail = email;
  }

  @override
  Future<void> signOut({SignOutScope scope = SignOutScope.local}) async {
    signedOut = true;
  }
}

class _FakeSupabaseClient extends Fake implements SupabaseClient {
  _FakeSupabaseClient(this._auth);

  final _FakeGoTrueClient _auth;

  @override
  GoTrueClient get auth => _auth;
}

void main() {
  group('AuthRepository', () {
    test('trims email on password reset and signs out cleanly', () async {
      final fakeAuth = _FakeGoTrueClient();
      final repo = AuthRepository(_FakeSupabaseClient(fakeAuth));

      await repo.sendPasswordReset('  mia@example.com  ');
      expect(fakeAuth.lastResetEmail, 'mia@example.com');

      await repo.signOut();
      expect(fakeAuth.signedOut, isTrue);
    });

    test(
      'calls signUp and skips profile upsert when session is null',
      () async {
        final fakeAuth = _FakeGoTrueClient();
        final repo = AuthRepository(_FakeSupabaseClient(fakeAuth));

        await repo.signUpCustomer(
          firstName: 'Damia',
          lastName: 'Faizal',
          email: '  damia@example.com  ',
          phone: '0123456789',
          password: 'Password123!',
        );

        expect(fakeAuth.lastSignUpEmail, 'damia@example.com');
      },
    );
  });
}
