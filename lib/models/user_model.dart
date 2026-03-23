bool _parseBool(dynamic v) {
  if (v == null) return false;
  if (v is bool) return v;
  if (v is int) return v != 0;
  if (v is String) return v.toLowerCase() == 'true';
  return false;
}

DateTime? _parseDate(dynamic v) {
  if (v == null) return null;
  try {
    return DateTime.parse(v.toString());
  } catch (_) {
    return null;
  }
}

class UserModel {
  final String? userId;
  final String phoneNumber;
  final String name;
  final String? profileImage;
  final String? about;
  final bool? isOnline;
  final DateTime? lastSeen;
  final DateTime? createdAt;

  UserModel({
    this.userId,
    required this.phoneNumber,
    required this.name,
    this.profileImage,
    this.about,
    this.isOnline = false,
    this.lastSeen,
    this.createdAt,
  });

  factory UserModel.fromMap(Map<String, dynamic> data) {
    return UserModel(
      userId: data['user_id']?.toString(),
      phoneNumber: data['phone_number']?.toString() ?? '',
      name: data['name']?.toString() ?? '',
      profileImage: data['profile_image']?.toString(),
      about: data['about']?.toString(),
      isOnline: _parseBool(data['is_online']),
      lastSeen: _parseDate(data['last_seen']),
      createdAt: _parseDate(data['created_at']),
    );
  }

  /// Full map for creating a new user document
  Map<String, dynamic> toCreateMap() {
    final map = <String, dynamic>{
      'user_id': userId,
      'phone_number': phoneNumber,
      'name': name,
      'about': about ?? 'Hey there! I am using ChatVault.',
      'is_online': isOnline ?? false,
      'created_at': createdAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
    };
    if (profileImage != null) map['profile_image'] = profileImage;
    if (lastSeen != null) map['last_seen'] = lastSeen!.toIso8601String();
    return map;
  }

  /// Partial map for updating user fields only
  Map<String, dynamic> toUpdateMap() {
    final map = <String, dynamic>{
      'name': name,
      'about': about,
    };
    if (profileImage != null) map['profile_image'] = profileImage;
    map['is_online'] = isOnline;
    if (lastSeen != null) map['last_seen'] = lastSeen!.toIso8601String();
    return map;
  }

  Map<String, dynamic> toMap() => toCreateMap();

  UserModel copyWith({
    String? userId,
    String? phoneNumber,
    String? name,
    String? profileImage,
    String? about,
    bool? isOnline,
    DateTime? lastSeen,
    DateTime? createdAt,
  }) {
    return UserModel(
      userId: userId ?? this.userId,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      name: name ?? this.name,
      profileImage: profileImage ?? this.profileImage,
      about: about ?? this.about,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
