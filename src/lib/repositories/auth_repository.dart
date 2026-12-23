import 'package:supabase_flutter/supabase_flutter.dart';

/// Abstracts authentication and role lookups so UI/providers stay decoupled from Supabase (`FR-01`, `FR-02`).
class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  /// Registers a customer account and creates a `profiles` row with role `customer`.
  Future<void> signUpCustomer({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String password,
  }) async {
    final AuthResponse response = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: <String, dynamic>{
        'first_name': firstName.trim(),
        'last_name': lastName.trim(),
        'phone': phone.trim(),
        'role': 'customer',
      },
    );

    final String? userId = response.user?.id;
    if (userId != null && response.session != null) {
      await _client.from('profiles').upsert(<String, dynamic>{
        'id': userId,
        'first_name': firstName.trim(),
        'last_name': lastName.trim(),
        'phone': phone.trim(),
        'role': 'customer',
      });
    }
  }

  /// Signs in with email/password and returns the user's role (`customer` or `owner`).
  Future<String> signInAndGetRole({
    required String email,
    required String password,
  }) async {
    final AuthResponse response = await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );

    final String? userId = response.user?.id;
    if (userId == null) {
      throw const AuthException('Unable to resolve authenticated user.');
    }

    final Map<String, dynamic>? profile = await _client
        .from('profiles')
        .select('role')
        .eq('id', userId)
        .maybeSingle();

    final String role = (profile?['role'] as String?) ?? 'customer';
    return role.toLowerCase();
  }

  /// Sends a password reset email via Supabase Auth.
  Future<void> sendPasswordReset(String email) async {
    await _client.auth.resetPasswordForEmail(email.trim());
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }
}
