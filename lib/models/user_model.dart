class UserModel {
  final int id;
  final String name;
  final String email;
  final String role;
  final String? department;
  final String? position;
  final String? phone;
  final String? profilePhoto;
  final bool forcePasswordChange;
  final DateTime? lastLoginAt;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.department,
    this.position,
    this.phone,
    this.profilePhoto,
    this.forcePasswordChange = false,
    this.lastLoginAt,
  });

  bool get isAdmin => role == 'admin';
  bool get isEmployee => role == 'employee';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as int,
      name: json['name'] as String,
      email: json['email'] as String,
      role: json['role'] as String,
      department: json['department'] as String?,
      position: json['position'] as String?,
      phone: json['phone'] as String?,
      profilePhoto: json['profile_photo'] as String?,
      forcePasswordChange: json['force_password_change'] == true,
      lastLoginAt: json['last_login_at'] != null
          ? DateTime.tryParse(json['last_login_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role,
    'department': department,
    'position': position,
    'phone': phone,
    'profile_photo': profilePhoto,
    'force_password_change': forcePasswordChange,
    'last_login_at': lastLoginAt?.toIso8601String(),
  };

  UserModel copyWith({
    int? id,
    String? name,
    String? email,
    String? role,
    String? department,
    String? position,
    String? phone,
    String? profilePhoto,
    bool? forcePasswordChange,
    DateTime? lastLoginAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      department: department ?? this.department,
      position: position ?? this.position,
      phone: phone ?? this.phone,
      profilePhoto: profilePhoto ?? this.profilePhoto,
      forcePasswordChange: forcePasswordChange ?? this.forcePasswordChange,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
    );
  }
}