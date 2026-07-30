import 'dart:math' as math;

import 'package:image/image.dart' as img;

import '../models/validation_result.dart';
import '../utils/constants.dart';

/// Comprobación flexible para trabajo agrícola en condiciones reales.
///
/// No intenta decidir si la fotografía contiene una hoja de plátano y no
/// bloquea por fondo, color verde, enfoque moderado o tamaño de la hoja dentro
/// del encuadre. Esas reglas producen demasiados falsos rechazos en campo.
/// Solo descarta imágenes que técnicamente no contienen información suficiente.
class ImageValidator {
  const ImageValidator();

  ValidationResult validate(img.Image source) {
    final analysisImage = _resizeForAnalysis(source);
    final brightness = _averageBrightness(analysisImage);
    final vegetationRatio = _vegetationRatio(analysisImage);
    final sharpness = _laplacianVariance(analysisImage);

    final metrics = ValidationMetrics(
      width: source.width,
      height: source.height,
      brightness: brightness,
      vegetationRatio: vegetationRatio,
      sharpness: sharpness,
    );

    final reasons = <String>[];

    if (math.min(source.width, source.height) < AppConstants.minimumImageSide) {
      reasons.add(
        'La imagen es demasiado pequeña para ser procesada. Seleccione la '
        'fotografía original o tome una nueva foto.',
      );
    }

    if (brightness < AppConstants.minimumBrightness) {
      reasons.add(
        'La fotografía está prácticamente negra y no contiene información '
        'visual suficiente.',
      );
    }

    if (brightness > AppConstants.maximumBrightness) {
      reasons.add(
        'La fotografía está prácticamente blanca y no contiene información '
        'visual suficiente.',
      );
    }

    return ValidationResult(
      isValid: reasons.isEmpty,
      reasons: reasons,
      metrics: metrics,
    );
  }

  img.Image _resizeForAnalysis(img.Image source) {
    const maxSide = 360;
    if (source.width <= maxSide && source.height <= maxSide) {
      return source;
    }

    if (source.width >= source.height) {
      return img.copyResize(
        source,
        width: maxSide,
        interpolation: img.Interpolation.linear,
      );
    }

    return img.copyResize(
      source,
      height: maxSide,
      interpolation: img.Interpolation.linear,
    );
  }

  double _averageBrightness(img.Image image) {
    var total = 0.0;
    var count = 0;
    const step = 2;

    for (var y = 0; y < image.height; y += step) {
      for (var x = 0; x < image.width; x += step) {
        final p = image.getPixel(x, y);
        total += 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
        count++;
      }
    }

    return count == 0 ? 0.0 : total / count;
  }

  /// Métrica informativa para pruebas de tesis. No bloquea la fotografía.
  double _vegetationRatio(img.Image image) {
    var vegetationPixels = 0;
    var sampledPixels = 0;
    const step = 2;

    for (var y = 0; y < image.height; y += step) {
      for (var x = 0; x < image.width; x += step) {
        final p = image.getPixel(x, y);
        final r = p.r.toDouble();
        final g = p.g.toDouble();
        final b = p.b.toDouble();

        final green = g > 42 &&
            g > b * 1.08 &&
            g >= r * 0.86 &&
            (g - b) > 8;
        final yellowGreen = r > 65 &&
            g > 60 &&
            b < 150 &&
            r > b * 1.15 &&
            g > b * 1.12 &&
            (r + g) > 165;

        if (green || yellowGreen) {
          vegetationPixels++;
        }
        sampledPixels++;
      }
    }

    return sampledPixels == 0 ? 0.0 : vegetationPixels / sampledPixels;
  }

  /// Métrica informativa para pruebas de tesis. No bloquea la fotografía.
  double _laplacianVariance(img.Image image) {
    if (image.width < 3 || image.height < 3) {
      return 0.0;
    }

    var sum = 0.0;
    var sumSquared = 0.0;
    var count = 0;
    const step = 2;

    double grayAt(int x, int y) {
      final p = image.getPixel(x, y);
      return 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
    }

    for (var y = 1; y < image.height - 1; y += step) {
      for (var x = 1; x < image.width - 1; x += step) {
        final center = grayAt(x, y);
        final laplacian = 4 * center -
            grayAt(x - 1, y) -
            grayAt(x + 1, y) -
            grayAt(x, y - 1) -
            grayAt(x, y + 1);
        sum += laplacian;
        sumSquared += laplacian * laplacian;
        count++;
      }
    }

    if (count == 0) {
      return 0.0;
    }

    final mean = sum / count;
    return (sumSquared / count) - (mean * mean);
  }
}
