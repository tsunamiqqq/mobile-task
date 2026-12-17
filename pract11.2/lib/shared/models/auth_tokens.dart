class AuthTokens {
  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;
  final String userEmail;
  final String userName;

  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    required this.userEmail,
    required this.userName,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  bool get isExpiringSoon =>
      DateTime.now().add(const Duration(seconds: 30)).isAfter(expiresAt);

  factory AuthTokens.fromJson(Map<String, dynamic> json) {
    final expiresIn = (json['expiresIn'] as num?)?.toInt() ?? 900;
    final expiresAtRaw = json['expiresAt'] as String?;
    final parsedExpiry = expiresAtRaw != null
        ? DateTime.tryParse(expiresAtRaw)
        : DateTime.now().add(Duration(seconds: expiresIn));

    return AuthTokens(
      accessToken: json['accessToken'] as String? ?? '',
      refreshToken: json['refreshToken'] as String? ?? '',
      expiresAt: parsedExpiry ?? DateTime.now().add(Duration(seconds: expiresIn)),
      userEmail: json['userEmail'] as String? ?? '',
      userName: json['userName'] as String? ?? 'Користувач',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'accessToken': accessToken,
      'refreshToken': refreshToken,
      'expiresAt': expiresAt.toIso8601String(),
      'userEmail': userEmail,
      'userName': userName,
    };
  }
}