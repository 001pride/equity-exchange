import 'package:equatable/equatable.dart';

class AuthSession extends Equatable {
  final String token;
  final String refreshToken;
  final String userId;
  final String accountId;

  const AuthSession({
    required this.token,
    required this.refreshToken,
    required this.userId,
    required this.accountId,
  });

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      token: json['token'] as String? ?? '',
      refreshToken: json['refreshToken'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      accountId: json['accountId'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'token': token,
      'refreshToken': refreshToken,
      'userId': userId,
      'accountId': accountId,
    };
  }

  AuthSession copyWith({
    String? token,
    String? refreshToken,
    String? userId,
    String? accountId,
  }) {
    return AuthSession(
      token: token ?? this.token,
      refreshToken: refreshToken ?? this.refreshToken,
      userId: userId ?? this.userId,
      accountId: accountId ?? this.accountId,
    );
  }

  @override
  List<Object?> get props => [token, refreshToken, userId, accountId];
}
