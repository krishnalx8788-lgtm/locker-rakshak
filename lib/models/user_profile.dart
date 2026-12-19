class UserProfile {
  final String fullName;
  final String phone;
  final String email;
  final String lockerId;

  const UserProfile({
    required this.fullName,
    required this.phone,
    required this.email,
    required this.lockerId,
  });

  static const UserProfile initial = UserProfile(
    fullName: 'Admin User',
    phone: '+91 98765 43210',
    email: 'admin@lockerrakshak.local',
    lockerId: 'LR-001 • Main Room',
  );

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'LR';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  UserProfile copyWith({
    String? fullName,
    String? phone,
    String? email,
    String? lockerId,
  }) {
    return UserProfile(
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      lockerId: lockerId ?? this.lockerId,
    );
  }
}
