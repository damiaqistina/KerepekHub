import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../repositories/auth_repository.dart';

/// Manages `UI-01` authentication state, error messages, and role routing (`FR-01`, `FR-02`).
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthRepository? repository})
    : _repository = repository ?? AuthRepository(Supabase.instance.client);

  final AuthRepository _repository;

  bool _isSubmitting = false;
  String? _errorMessage;
  String? _role;

  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get role => _role;

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<bool> registerCustomer({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String password,
  }) async {
    _setSubmitting(true);
    try {
      await _repository.signUpCustomer(
        firstName: firstName,
        lastName: lastName,
        email: email,
        phone: phone,
        password: password,
      );
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } on PostgrestException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Registration failed. Please try again.';
      return false;
    } finally {
      _setSubmitting(false);
    }
  }

  Future<String?> login({
    required String email,
    required String password,
  }) async {
    _setSubmitting(true);
    try {
      final String resolvedRole = await _repository.signInAndGetRole(
        email: email,
        password: password,
      );
      _role = resolvedRole;
      return resolvedRole;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return null;
    } on PostgrestException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Login failed. Please check your credentials.';
      return null;
    } finally {
      _setSubmitting(false);
    }
  }

  Future<bool> resetPassword(String email) async {
    _setSubmitting(true);
    try {
      await _repository.sendPasswordReset(email);
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Could not send reset email.';
      return false;
    } finally {
      _setSubmitting(false);
    }
  }

  Future<void> signOut() async {
    await _repository.signOut();
    _role = null;
    notifyListeners();
  }

  void _setSubmitting(bool value) {
    _isSubmitting = value;
    if (value) _errorMessage = null;
    notifyListeners();
  }
}
