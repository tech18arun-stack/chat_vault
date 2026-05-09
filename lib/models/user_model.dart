import 'package:appwrite/models.dart';
import '../core/utils/model_helpers.dart';

class UserModel {
  final String? userId;
  final String phoneNumber;
  final String name;
  final String? username; // Added
  final String? profileImage;
  final String? about;
  final String? publicKey;
  final bool isOnline;
  final DateTime? lastSeen;
  final DateTime? createdAt;

  // Privacy and Verification
  final bool showLastSeen; // Added
  final bool showProfilePhoto; // Added
  final bool showStatus; // Added
  final bool isVerified; // Added

  UserModel({
    this.userId,
    required this.phoneNumber,
    required this.name,
    this.username,
    this.profileImage,
    this.about,
    this.publicKey,
    this.isOnline = false,
    this.lastSeen,
    this.createdAt,
    this.showLastSeen = true,
    this.showProfilePhoto = true,
    this.showStatus = true,
    this.isVerified = false,
  });

  factory UserModel.fromMap(Map<String, dynamic> data) {
    return UserModel(
      userId: data['user_id']?.toString() ?? data['\$id']?.toString(),
      phoneNumber: data['phone_number']?.toString() ?? '',
      name: data['name']?.toString() ?? '',
      username: data['username']?.toString(),
      profileImage: data['profile_image']?.toString(),
      about: data['about']?.toString(),
      publicKey: data['public_key']?.toString(),
      isOnline: parseBool(data['is_online']),
      lastSeen: parseDate(data['last_seen']),
      createdAt: parseDate(data['created_at']),
      showLastSeen: parseBool(data['show_last_seen'] ?? true),
      showProfilePhoto: parseBool(data['show_profile_photo'] ?? true),
      showStatus: parseBool(data['show_status'] ?? true),
      isVerified: parseBool(data['is_verified']),
    );
  }

  factory UserModel.fromDocument(Document doc) {
    return UserModel.fromMap(doc.data);
  }

  /// Full map for creating a new user document
  Map<String, dynamic> toCreateMap() {
    final map = <String, dynamic>{
      'user_id': userId,
      'phone_number': phoneNumber,
      'name': name,
      'about': about ?? 'Hey there! I am using ChatVault.',
      'is_online': isOnline,
      'created_at': createdAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
    };
    if (username != null) map['username'] = username;
    if (profileImage != null) map['profile_image'] = profileImage;
    if (publicKey != null) map['public_key'] = publicKey;
    if (lastSeen != null) map['last_seen'] = lastSeen!.toIso8601String();
    return map;
  }

  /// Partial map for updating user fields only
  Map<String, dynamic> toUpdateMap() {
    final map = <String, dynamic>{
      'name': name,
      'about': about,
      'username': username,
      'is_online': isOnline,
    };
    if (profileImage != null) map['profile_image'] = profileImage;
    if (lastSeen != null) map['last_seen'] = lastSeen!.toIso8601String();
    return map;
  }

  Map<String, dynamic> toMap() => toCreateMap();

  UserModel copyWith({
    String? userId,
    String? phoneNumber,
    String? name,
    String? username,
    String? profileImage,
    String? about,
    String? publicKey,
    bool? isOnline,
    DateTime? lastSeen,
    DateTime? createdAt,
    bool? showLastSeen,
    bool? showProfilePhoto,
    bool? showStatus,
    bool? isVerified,
  }) {
    return UserModel(
      userId: userId ?? this.userId,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      name: name ?? this.name,
      username: username ?? this.username,
      profileImage: profileImage ?? this.profileImage,
      about: about ?? this.about,
      publicKey: publicKey ?? this.publicKey,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
      createdAt: createdAt ?? this.createdAt,
      showLastSeen: showLastSeen ?? this.showLastSeen,
      showProfilePhoto: showProfilePhoto ?? this.showProfilePhoto,
      showStatus: showStatus ?? this.showStatus,
      isVerified: isVerified ?? this.isVerified,
    );
  }
}
