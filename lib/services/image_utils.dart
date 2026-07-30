import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../utils/constants.dart';

class ImageUtils {
  ImageUtils._();

  static img.Image? decode(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      return null;
    }
    return img.bakeOrientation(decoded);
  }

  static img.Image prepareForModel(
    img.Image source, {
    required int width,
    required int height,
  }) {
    // El entrenamiento utilizó tf.image.resize sobre la imagen completa.
    // No hacemos recorte central porque podría eliminar lesiones de los bordes.
    return img.copyResize(
      source,
      width: width,
      height: height,
      interpolation: img.Interpolation.linear,
    );
  }

  static List<List<List<List<double>>>> toFloatInput(
    img.Image source, {
    required int width,
    required int height,
  }) {
    final prepared = prepareForModel(source, width: width, height: height);

    return <List<List<List<double>>>>[
      List<List<List<double>>>.generate(height, (y) {
        return List<List<double>>.generate(width, (x) {
          final pixel = prepared.getPixel(x, y);
          return <double>[
            (pixel.r.toDouble() - AppConstants.inputMean) /
                AppConstants.inputStd,
            (pixel.g.toDouble() - AppConstants.inputMean) /
                AppConstants.inputStd,
            (pixel.b.toDouble() - AppConstants.inputMean) /
                AppConstants.inputStd,
          ];
        }, growable: false);
      }, growable: false),
    ];
  }
}
