class AppConstants {
  AppConstants._();

  static const String appName = 'Sigatoka IA';
  static const String modelAsset = 'assets/modelo_sigatoka.tflite';
  static const String labelsAsset = 'assets/labels.txt';
  static const String leafValidatorModelAsset =
      'assets/validador_hoja.tflite';
  static const String leafValidatorLabelsAsset =
      'assets/labels_validador.txt';
  static const String leafValidatorConfigAsset =
      'assets/validador_config.json';

  static const int expectedInputWidth = 224;
  static const int expectedInputHeight = 224;
  static const int expectedChannels = 3;

  /// El modelo final ya incorpora internamente la normalización
  /// MobileNetV2 (x / 127.5 - 1). Por eso Flutter envía RGB float32
  /// directamente en el rango 0..255, sin dividir nuevamente por 255.
  static const double inputMean = 0.0;
  static const double inputStd = 1.0;

  /// Umbral informativo. Una confianza menor NO bloquea el análisis:
  /// la aplicación muestra el resultado acompañado de una advertencia.
  static const double minimumPredictionConfidence = 0.55;

  static const double defaultLeafThreshold = 0.70;
  static const double defaultUncertainLeafThreshold = 0.55;

  /// Validación mínima de archivo, no de composición fotográfica.
  ///
  /// La aplicación NO exige fondo limpio, porcentaje de color verde, hoja
  /// completa ni un encuadre exacto. Solo se bloquean archivos demasiado
  /// pequeños o fotografías prácticamente negras/blancas, donde no existe
  /// información visual suficiente para el modelo.
  static const int minimumImageSide = 96;
  static const double minimumBrightness = 10.0;
  static const double maximumBrightness = 248.0;

  static const int maxHistoryItems = 50;
  static const String historyKey = 'sigatoka_scan_history_v1';
}
