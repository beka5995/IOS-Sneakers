import 'package:equatable/equatable.dart';

class DiaryEntry extends Equatable {
  final String id, photoPath, caption;
  final DateTime timestamp;
  final double latitude, longitude, accuracy, altitude;
  const DiaryEntry({
    required this.id,
    required this.photoPath,
    required this.caption,
    required this.timestamp,
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.altitude,
  });
  Map<String, dynamic> toJson() => {
    'id': id,
    'photoPath': photoPath,
    'caption': caption,
    'timestamp': timestamp.toIso8601String(),
    'latitude': latitude,
    'longitude': longitude,
    'accuracy': accuracy,
    'altitude': altitude,
  };
  factory DiaryEntry.fromJson(Map<String, dynamic> data) => DiaryEntry(
    id: data['id'] as String,
    photoPath: data['photoPath'] as String,
    caption: data['caption'] as String,
    timestamp: DateTime.parse(data['timestamp'] as String),
    latitude: (data['latitude'] as num).toDouble(),
    longitude: (data['longitude'] as num).toDouble(),
    accuracy: (data['accuracy'] as num).toDouble(),
    altitude: (data['altitude'] as num).toDouble(),
  );
  @override
  List<Object?> get props => [
    id,
    photoPath,
    caption,
    timestamp,
    latitude,
    longitude,
    accuracy,
    altitude,
  ];
}
