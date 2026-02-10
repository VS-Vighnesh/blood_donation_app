class Emergency {
  final String id;
  final String userId;
  final String message;
  final DateTime timestamp;
  final double? latitude;
  final double? longitude;

  Emergency({
    required this.id,
    required this.userId,
    required this.message,
    required this.timestamp,
    this.latitude,
    this.longitude,
  });

  factory Emergency.fromJson(Map<String, dynamic> json) => Emergency(
    id: json['id'] as String,
    userId: json['userId'] as String,
    message: json['message'] as String,
    timestamp: DateTime.parse(json['timestamp'] as String),
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'message': message,
    'timestamp': timestamp.toIso8601String(),
    'latitude': latitude,
    'longitude': longitude,
  };
}
