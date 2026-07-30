class LeafValidation {
  const LeafValidation({
    required this.probabilityNoLeaf,
    required this.probabilityLeaf,
    required this.leafThreshold,
    required this.uncertainThreshold,
  });

  final double probabilityNoLeaf;
  final double probabilityLeaf;
  final double leafThreshold;
  final double uncertainThreshold;

  bool get isLeaf => probabilityLeaf >= leafThreshold;

  bool get isUncertain =>
      probabilityLeaf >= uncertainThreshold && probabilityLeaf < leafThreshold;

  String get message {
    if (isLeaf) {
      return '';
    }
    if (isUncertain) {
      return 'No se pudo identificar claramente una hoja de plátano. '
          'Acérquese a la hoja, procure que sea visible y tome otra fotografía.';
    }
    return 'Formato no válido. No se detectó una hoja de plátano en la imagen.';
  }
}
