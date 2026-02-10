class UserModel {
  final String uid;
  final String name;
  final String email;
  final String bloodGroup;
  final String phone;
  final DateTime? lastDonation;
  final int rewardPoints;
  final bool isEligible;
  final String? city;
  final bool isAdmin; // NEW: Admin role flag
  final DateTime createdAt;
  
  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.bloodGroup,
    required this.phone,
    this.lastDonation,
    this.rewardPoints = 0,
    this.isEligible = true,
    this.city,
    this.isAdmin = false, // Default: not an admin
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();
  
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'bloodGroup': bloodGroup,
      'phone': phone,
      'lastDonation': lastDonation?.toIso8601String(),
      'rewardPoints': rewardPoints,
      'isEligible': isEligible,
      'city': city,
      'isAdmin': isAdmin,
      'createdAt': createdAt.toIso8601String(),
    };
  }
  
  factory UserModel.fromMap(Map<String, dynamic> map) {
    // Safe string getter - returns non-null String
    String safeGetString(String key, String defaultValue) {
      final value = map[key];
      if (value == null) return defaultValue;
      if (value is String) return value;
      return value.toString();
    }
    
    // Safe int getter - returns non-null int
    int safeGetInt(String key, int defaultValue) {
      final value = map[key];
      if (value == null) return defaultValue;
      if (value is int) return value;
      if (value is num) return value.toInt();
      return defaultValue;
    }
    
    // Safe bool getter - returns non-null bool
    bool safeGetBool(String key, bool defaultValue) {
      final value = map[key];
      if (value == null) return defaultValue;
      if (value is bool) return value;
      return defaultValue;
    }
    
    // Safe DateTime parser - returns nullable DateTime
    DateTime? parseDateTime(dynamic value) {
      if (value == null) return null;
      if (value is DateTime) return value;
      if (value is String) {
        try {
          return DateTime.parse(value);
        } catch (e) {
          return null;
        }
      }
      // Handle Firestore Timestamp
      try {
        return (value as dynamic).toDate() as DateTime;
      } catch (e) {
        return null;
      }
    }
    
    return UserModel(
      uid: safeGetString('uid', ''),
      name: safeGetString('name', ''),
      email: safeGetString('email', ''),
      bloodGroup: safeGetString('bloodGroup', ''),
      phone: safeGetString('phone', ''),
      lastDonation: parseDateTime(map['lastDonation']),
      rewardPoints: safeGetInt('rewardPoints', 0),
      isEligible: safeGetBool('isEligible', true),
      city: map['city'] as String?,
      isAdmin: safeGetBool('isAdmin', false),
      createdAt: parseDateTime(map['createdAt']),
    );
  }
  
  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? bloodGroup,
    String? phone,
    DateTime? lastDonation,
    int? rewardPoints,
    bool? isEligible,
    String? city,
    bool? isAdmin,
    DateTime? createdAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      phone: phone ?? this.phone,
      lastDonation: lastDonation ?? this.lastDonation,
      rewardPoints: rewardPoints ?? this.rewardPoints,
      isEligible: isEligible ?? this.isEligible,
      city: city ?? this.city,
      isAdmin: isAdmin ?? this.isAdmin,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}