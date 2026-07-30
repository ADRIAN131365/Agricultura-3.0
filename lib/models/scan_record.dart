import 'prediction.dart';

class ScanRecord {
  const ScanRecord({
    required this.id,
    required this.imagePath,
    required this.prediction,
    required this.createdAt,
  });

  final String id;
  final String imagePath;
  final Prediction prediction;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'imagePath': imagePath,
        'prediction': prediction.toJson(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory ScanRecord.fromJson(Map<String, dynamic> json) {
    return ScanRecord(
      id: json['id'] as String? ?? '',
      imagePath: json['imagePath'] as String? ?? '',
      prediction: Prediction.fromJson(
        json['prediction'] as Map<String, dynamic>? ??
            const <String, dynamic>{},
      ),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
