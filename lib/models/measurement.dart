import 'package:uuid/uuid.dart';

class Measurement {
  final String id;
  final DateTime timestamp;
  final double heartRate;
  final int afPrediction; // 0 = Normal, 1 = Possible AF
  final int confidence;
  final String rhythm;

  Measurement({
    String? id,
    required this.timestamp,
    required this.heartRate,
    required this.afPrediction,
    required this.confidence,
    required this.rhythm,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'heartRate': heartRate,
      'afPrediction': afPrediction,
      'confidence': confidence,
      'rhythm': rhythm,
    };
  }

  factory Measurement.fromMap(Map<String, dynamic> map) {
    return Measurement(
      id: map['id'],
      timestamp: DateTime.parse(map['timestamp']),
      heartRate: (map['heartRate'] as num).toDouble(),
      afPrediction: map['afPrediction'],
      confidence: map['confidence'],
      rhythm: map['rhythm'],
    );
  }
}
