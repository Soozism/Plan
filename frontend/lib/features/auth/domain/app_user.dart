/// Authenticated owner profile as returned by `/identity/*`.
class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    this.firstName = '',
    this.lastName = '',
    this.isActive = true,
    this.isVerified = false,
    this.timezone,
    this.locale,
    this.avatarUrl,
  });

  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final bool isActive;
  final bool isVerified;
  final String? timezone;
  final String? locale;
  final String? avatarUrl;

  String get fullName {
    final joined = '$firstName $lastName'.trim();
    return joined.isEmpty ? email : joined;
  }

  String get initials {
    final first = firstName.trim();
    final last = lastName.trim();
    if (first.isNotEmpty || last.isNotEmpty) {
      return '${first.isEmpty ? '' : first[0]}${last.isEmpty ? '' : last[0]}'
          .toUpperCase();
    }
    return email.isEmpty ? '?' : email[0].toUpperCase();
  }

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: (json['id'] ?? '').toString(),
        email: (json['email'] ?? '').toString(),
        firstName: (json['first_name'] ?? '').toString(),
        lastName: (json['last_name'] ?? '').toString(),
        isActive: json['is_active'] as bool? ?? true,
        isVerified: json['is_verified'] as bool? ?? false,
        timezone: json['timezone'] as String?,
        locale: json['locale'] as String?,
        avatarUrl: (json['avatar'] as String?)?.trim().isNotEmpty == true
            ? (json['avatar'] as String).trim()
            : null,
      );

  Map<String, dynamic> toJson() => {
        'email': email,
        'first_name': firstName,
        'last_name': lastName,
        'timezone': timezone,
        'locale': locale,
      };
}
