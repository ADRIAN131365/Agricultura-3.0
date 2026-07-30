import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../models/prediction.dart';
import '../utils/constants.dart';
import 'image_utils.dart';

class ModelInfo {
  const ModelInfo({
    required this.inputShape,
    required this.outputShape,
    required this.inputType,
    required this.outputType,
    required this.labels,
  });

  final List<int> inputShape;
  final List<int> outputShape;
  final String inputType;
  final String outputType;
  final List<String> labels;
}

class ClassifierService {
  ClassifierService._();

  static final ClassifierService instance = ClassifierService._();

  Interpreter? _interpreter;
  List<String> _labels = const <String>[];
  ModelInfo? _modelInfo;

  bool get isLoaded => _interpreter != null && _labels.isNotEmpty;
  ModelInfo? get modelInfo => _modelInfo;

  Future<ModelInfo> load() async {
    if (_modelInfo != null && _interpreter != null) {
      return _modelInfo!;
    }

    final labelsText = await rootBundle.loadString(AppConstants.labelsAsset);
    _labels = labelsText
        .split(RegExp(r'\r?\n'))
        .map((label) => label.trim())
        .where((label) => label.isNotEmpty)
        .toList(growable: false);

    if (_labels.isEmpty) {
      throw StateError('El archivo labels.txt no contiene categorías.');
    }

    _interpreter = await Interpreter.fromAsset(AppConstants.modelAsset);
    final inputTensor = _interpreter!.getInputTensor(0);
    final outputTensor = _interpreter!.getOutputTensor(0);
    final inputShape = List<int>.from(inputTensor.shape);
    final outputShape = List<int>.from(outputTensor.shape);

    if (inputShape.length != 4 || inputShape.first != 1) {
      throw StateError(
        'Entrada TFLite no compatible: $inputShape. Se esperaba [1, alto, ancho, 3].',
      );
    }
    if (inputShape.last != AppConstants.expectedChannels) {
      throw StateError(
        'El modelo debe recibir imágenes RGB de 3 canales. Entrada: $inputShape.',
      );
    }
    if (inputShape[1] != AppConstants.expectedInputHeight ||
        inputShape[2] != AppConstants.expectedInputWidth) {
      throw StateError(
        'El modelo usa una entrada ${inputShape[2]} × ${inputShape[1]}; '
        'la aplicación está configurada para '
        '${AppConstants.expectedInputWidth} × ${AppConstants.expectedInputHeight}.',
      );
    }
    if (!inputTensor.type.toString().toLowerCase().contains('float32')) {
      throw StateError(
        'El modelo debe tener entrada float32. Tipo detectado: ${inputTensor.type}.',
      );
    }
    if (!outputTensor.type.toString().toLowerCase().contains('float32')) {
      throw StateError(
        'El modelo debe tener salida float32. Tipo detectado: ${outputTensor.type}.',
      );
    }

    final outputClasses = outputShape.isEmpty ? 0 : outputShape.last;
    if (outputClasses != _labels.length) {
      throw StateError(
        'El modelo devuelve $outputClasses clases, pero labels.txt contiene '
        '${_labels.length}.',
      );
    }

    _modelInfo = ModelInfo(
      inputShape: inputShape,
      outputShape: outputShape,
      inputType: inputTensor.type.toString(),
      outputType: outputTensor.type.toString(),
      labels: List<String>.unmodifiable(_labels),
    );
    return _modelInfo!;
  }

  Future<Prediction> classify(img.Image image) async {
    final info = await load();
    final interpreter = _interpreter!;

    final inputHeight = info.inputShape[1];
    final inputWidth = info.inputShape[2];
    final input = ImageUtils.toFloatInput(
      image,
      width: inputWidth,
      height: inputHeight,
    );

    final output = _createOutputBuffer(info.outputShape);
    interpreter.run(input, output);

    final rawScores = _flattenOutput(output, info.outputShape);
    if (rawScores.length != _labels.length) {
      throw StateError(
        'La inferencia devolvió ${rawScores.length} valores para '
        '${_labels.length} etiquetas.',
      );
    }

    final probabilities = _asProbabilities(rawScores);
    var bestIndex = 0;
    for (var i = 1; i < probabilities.length; i++) {
      if (probabilities[i] > probabilities[bestIndex]) {
        bestIndex = i;
      }
    }

    return Prediction(
      rawLabel: _labels[bestIndex],
      confidence: probabilities[bestIndex],
      probabilities: <String, double>{
        for (var i = 0; i < _labels.length; i++) _labels[i]: probabilities[i],
      },
    );
  }

  Object _createOutputBuffer(List<int> shape) {
    if (shape.length == 2 && shape.first == 1) {
      return <List<double>>[
        List<double>.filled(shape.last, 0.0, growable: false),
      ];
    }
    if (shape.length == 1) {
      return List<double>.filled(shape.first, 0.0, growable: false);
    }
    throw StateError('Forma de salida TFLite no compatible: $shape');
  }

  List<double> _flattenOutput(Object output, List<int> shape) {
    if (shape.length == 2) {
      final rows = output as List<List<double>>;
      return List<double>.from(rows.first);
    }
    return List<double>.from(output as List<double>);
  }

  List<double> _asProbabilities(List<double> scores) {
    final allFinite = scores.every((value) => value.isFinite);
    if (!allFinite) {
      throw StateError('El modelo devolvió valores no numéricos.');
    }

    final sum = scores.fold<double>(0.0, (total, value) => total + value);
    final alreadyProbabilities = scores.every(
          (value) => value >= 0.0 && value <= 1.0,
        ) &&
        sum > 0.90 &&
        sum < 1.10;

    if (alreadyProbabilities) {
      return scores.map((value) => value / sum).toList(growable: false);
    }

    final maxScore = scores.reduce((a, b) => a > b ? a : b);
    final exponentials = scores
        .map((value) => math.exp(value - maxScore))
        .toList(growable: false);
    final expSum = exponentials.fold<double>(
      0.0,
      (total, value) => total + value,
    );
    return exponentials
        .map((value) => value / expSum)
        .toList(growable: false);
  }

  void close() {
    _interpreter?.close();
    _interpreter = null;
    _modelInfo = null;
    _labels = const <String>[];
  }
}
