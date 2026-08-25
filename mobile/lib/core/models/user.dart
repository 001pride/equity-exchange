import 'package:equatable/equatable.dart';

enum UserStatus { pendingKyc, active, suspended }

enum UserLanguage { fr, en }

class User extends Equatable {
  final String id;
  final String phoneNumber;
  final String? email;
  final String? firstName;
  final String? lastName;
  final DateTime? dateOfBirth;
  final UserLanguage preferredLanguage;
  final UserStatus status;
  final DateTime? createdAt;

  const User({
    required this.id,
    required this.phoneNumber,
    this.email,
    this.firstName,
    this.lastName,
    this.dateOfBirth,
    this.preferredLanguage = UserLanguage.fr,
    this.status = UserStatus.pendingKyc,
    this.createdAt,
  });

  String get fullName {
    final first = firstName ?? '';
    final last = lastName ?? '';
    final combined = '$first $last'.trim();
    return combined.isNotEmpty ? combined : phoneNumber;
  }

  factory User.fromJson(Map<String, dynamic> json) {
    UserLanguage parseLanguage(String? lang) {
      if (lang?.toUpperCase() == 'EN') return UserLanguage.en;
      return UserLanguage.fr;
    }

    UserStatus parseStatus(String? st) {
      switch (st?.toUpperCase()) {
        case 'ACTIVE':
          return UserStatus.active;
        case 'SUSPENDED':
          return UserStatus.suspended;
        default:
          return UserStatus.pendingKyc;
      }
    }

    return User(
      id: json['id'] as String? ?? json['userId'] as String? ?? '',
      phoneNumber: json['phoneNumber'] as String? ?? '',
      email: json['email'] as String?,
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
      dateOfBirth: json['dateOfBirth'] != null
          ? DateTime.tryParse(json['dateOfBirth'] as String)
          : null,
      preferredLanguage: parseLanguage(json['preferredLanguage'] as String?),
      status: parseStatus(json['status'] as String?),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'phoneNumber': phoneNumber,
      if (email != null) 'email': email,
      if (firstName != null) 'firstName': firstName,
      if (lastName != null) 'lastName': lastName,
      if (dateOfBirth != null) 'dateOfBirth': dateOfBirth!.toIso8601String(),
      'preferredLanguage': preferredLanguage == UserLanguage.en ? 'EN' : 'FR',
      'status': status.name.toUpperCase(),
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    };
  }

  User copyWith({
    String? id,
    String? phoneNumber,
    String? email,
    String? firstName,
    String? lastName,
    DateTime? dateOfBirth,
    UserLanguage? preferredLanguage,
    UserStatus? status,
    DateTime? createdAt,
  }) {
    return User(
      id: id ?? this.id,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        phoneNumber,
        email,
        firstName,
        lastName,
        dateOfBirth,
        preferredLanguage,
        status,
        createdAt,
      ];
}
