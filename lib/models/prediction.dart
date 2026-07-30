import '../services/diagnosis_service.dart';

class Prediction {
  const Prediction({
    required this.rawLabel,
    required this.confidence,
    required this.probabilities,
  });

  final String rawLabel;
  final double confidence;
  final Map<String, double> probabilities;

  String get displayLabel => DiagnosisService.displayLabel(rawLabel);

  bool get isLowConfidence => confidence < 0.55;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'rawLabel': rawLabel,
        'confidence': confidence,
        'probabilities': probabilities,
      };

  factory Prediction.fromJson(Map<String, dynamic> json) {
    final rawProbabilities = json['probabilities'] as Map<String, dynamic>? ??
        const <String, dynamic>{};

    return Prediction(
      rawLabel: json['rawLabel'] as String? ?? 'desconocido',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      probabilities: rawProbabilities.map(
        (key, value) => MapEntry(key, (value as num).toDouble()),
      ),
    );
  }
}
