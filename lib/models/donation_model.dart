class Donation {
  final String id;
  final String donorId;
  final String bloodGroup;
  final DateTime date;
  final String location;

  Donation({
    required this.id,
    required this.donorId,
    required this.bloodGroup,
    required this.date,
    required this.location,
  });

  factory Donation.fromJson(Map<String, dynamic> json) => Donation(
    id: json['id'] as String,
    donorId: json['donorId'] as String,
    bloodGroup: json['bloodGroup'] as String,
    date: DateTime.parse(json['date'] as String),
    location: json['location'] as String,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'donorId': donorId,
    'bloodGroup': bloodGroup,
    'date': date.toIso8601String(),
    'location': location,
  };
}
