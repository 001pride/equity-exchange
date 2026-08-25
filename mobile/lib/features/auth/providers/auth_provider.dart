import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../core/api/api_client.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/models/models.dart';
import '../../../core/websocket/websocket_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiClient apiClient;
  final WebSocketService wsService;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  User? _currentUser;
  Account? _currentAccount;
  AuthSession? _session;
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;

  AuthProvider({
    required this.apiClient,
    required this.wsService,
  });

  // ── Public Getters 

  User? get currentUser => _currentUser;
  Account? get currentAccount => _currentAccount;
  AuthSession? get session => _session;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  bool get isAuthenticated => _session != null && _session!.token.isNotEmpty;
  String? get errorMessage => _errorMessage;
  String? get accountId => _session?.accountId ?? _currentAccount?.id;
  String? get userId => _session?.userId ?? _currentUser?.id;

  // ── Auto-Login on App Startup 

  Future<void> tryAutoLogin() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final token = await _storage.read(key: 'access_token');
      final refreshToken = await _storage.read(key: 'refresh_token');
      final userId = await _storage.read(key: 'user_id');
      final accountId = await _storage.read(key: 'account_id');

      if (token != null && refreshToken != null && accountId != null) {
        _session = AuthSession(
          token: token,
          refreshToken: refreshToken,
          userId: userId ?? '',
          accountId: accountId,
        );

        // Fetch user profile and account details
        await _fetchAccountAndProfile();

        // Connect WebSocket for live notifications
        wsService.connect(accountId);
      }
    } catch (e) {
      debugPrint('Auto-login failed: $e');
      await _clearStoredSession();
    } finally {
      _isLoading = false;
      _isInitialized = true;
      notifyListeners();
    }
  }

  void forceInitialized() {
  _isLoading = false;
  _isInitialized = true;
  notifyListeners();
  }
  
  // ── Login 

  Future<bool> login({
    required String phoneNumber,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await apiClient.login(phoneNumber, password);
      final session = AuthSession.fromJson(res);
      _session = session;

      await _persistSession(session);
      await _fetchAccountAndProfile();

      wsService.connect(session.accountId);

      _isLoading = false;
      notifyListeners();
      return true;
    } on AppError catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'An unexpected error occurred during login.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ── Register 

  Future<bool> register({
    required String phoneNumber,
    required String password,
    required String firstName,
    required String lastName,
    required DateTime dateOfBirth,
    String? email,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final body = {
        'phoneNumber': phoneNumber,
        'password': password,
        'firstName': firstName,
        'lastName': lastName,
        'dateOfBirth': dateOfBirth.toIso8601String(),
        if (email != null && email.isNotEmpty) 'email': email,
      };

      final res = await apiClient.register(body);
      final session = AuthSession.fromJson(res);
      _session = session;

      await _persistSession(session);
      await _fetchAccountAndProfile();

      wsService.connect(session.accountId);

      _isLoading = false;
      notifyListeners();
      return true;
    } on AppError catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'An unexpected error occurred during registration.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ── Profile Updates 

  Future<bool> updateProfile({
    String? email,
    UserLanguage? preferredLanguage,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final body = <String, dynamic>{};
      if (email != null) body['email'] = email;
      if (preferredLanguage != null) {
        body['preferredLanguage'] =
            preferredLanguage == UserLanguage.en ? 'EN' : 'FR';
      }

      await apiClient.updateProfile(body);
      await _fetchAccountAndProfile();

      _isLoading = false;
      notifyListeners();
      return true;
    } on AppError catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updatePhone(String newPhone) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await apiClient.updatePhone(newPhone);
      if (_currentUser != null) {
        _currentUser = _currentUser!.copyWith(phoneNumber: newPhone);
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } on AppError catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await apiClient.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } on AppError catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ── Logout 

  Future<void> logout() async {
    wsService.disconnect();
    await _clearStoredSession();
    _session = null;
    _currentUser = null;
    _currentAccount = null;
    _errorMessage = null;
    notifyListeners();
  }

  // ── Helpers 

  Future<void> _fetchAccountAndProfile() async {
    try {
      final accountData = await apiClient.getMyAccount();
      _currentAccount = Account.fromJson(accountData);

      // Attempt to load user me if available
      try {
        final meData = await apiClient.getMe();
        _currentUser ??= User.fromJson(meData);
      } catch (_) {}
    } catch (e) {
      debugPrint('Error fetching account data: $e');
    }
  }

  Future<void> _persistSession(AuthSession session) async {
    await _storage.write(key: 'access_token', value: session.token);
    await _storage.write(key: 'refresh_token', value: session.refreshToken);
    await _storage.write(key: 'user_id', value: session.userId);
    await _storage.write(key: 'account_id', value: session.accountId);
  }

  Future<void> _clearStoredSession() async {
    await _storage.delete(key: 'access_token');
    await _storage.delete(key: 'refresh_token');
    await _storage.delete(key: 'user_id');
    await _storage.delete(key: 'account_id');
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
