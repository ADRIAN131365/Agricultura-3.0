class ValidationMetrics {
  const ValidationMetrics({
    required this.width,
    required this.height,
    required this.brightness,
    required this.vegetationRatio,
    required this.sharpness,
  });

  final int width;
  final int height;
  final double brightness;
  final double vegetationRatio;
  final double sharpness;
}

class ValidationResult {
  const ValidationResult({
    required this.isValid,
    required this.reasons,
    required this.metrics,
  });

  final bool isValid;
  final List<String> reasons;
  final ValidationMetrics metrics;
}
