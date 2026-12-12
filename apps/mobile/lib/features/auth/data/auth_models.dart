import '../../../core/i18n/app_strings.dart';

/// The signed-in account, mirroring the API's `User` (`apps/backend/src/shared/types.ts`).
class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    this.email,
    this.role = 'reporter',
    this.avatar = '',
    this.phone,
    this.phoneVerified = false,
  });

  final String id;
  final String name;
  final String? email;

  /// reporter · volunteer · vet · admin
  final String role;
  final String avatar;
  final String? phone;
  final bool phoneVerified;

  bool get isAdmin => role == 'admin';

  String roleLabelFor(AppStrings strings) => switch (role) {
    'admin' => strings['role.admin'],
    'vet' => strings['role.vet'],
    'volunteer' => strings['role.volunteer'],
    _ => strings['role.reporter'],
  };

  String get initial =>
      name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

  static AuthUser? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final name = raw['name'];
    if (id is! String || name is! String) return null;
    return AuthUser(
      id: id,
      name: name,
      email: raw['email'] is String ? raw['email'] as String : null,
      role: raw['role'] is String ? raw['role'] as String : 'reporter',
      avatar: raw['avatar'] is String ? raw['avatar'] as String : '',
      phone: raw['phone'] is String ? raw['phone'] as String : null,
      phoneVerified: raw['phoneVerified'] == true,
    );
  }
}

/// What `POST /auth/register` and `resend-code` answer: the code is only
/// present outside production (the SMS provider is `console` locally).
class OtpSent {
  const OtpSent({required this.phone, this.code});

  final String phone;
  final String? code;

  static OtpSent fromJson(Map<String, dynamic> json) => OtpSent(
    phone: json['phone'] is String ? json['phone'] as String : '',
    code: json['code'] is String ? json['code'] as String : null,
  );
}
