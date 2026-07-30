import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../models/leaf_validation.dart';
import '../utils/constants.dart';
import 'image_utils.dart';

class LeafValidatorInfo {
  const LeafValidatorInfo({
    required this.inputShape,
    required this.outputShape,
    required this.labels,
    required this.leafThreshold,
    required this.uncertainThreshold,
  });

  final List<int> inputShape;
  final List<int> outputShape;
  final List<String> labels;
  final double leafThreshold;
  final double uncertainThreshold;
}

class LeafValidatorService {
  LeafValidatorService._();

  static final LeafValidatorService instance = LeafValidatorService._();

  Interpreter? _interpreter;
  List<String> _labels = const <String>[];
  LeafValidatorInfo? _info;

  bool get isLoaded => _interpreter != null && _info != null;
  LeafValidatorInfo? get info => _info;

  Future<LeafValidatorInfo> load() async {
    if (_interpreter != null && _info != null) {
      return _info!;
    }

    final labelsText =
        await rootBundle.loadString(AppConstants.leafValidatorLabelsAsset);
    _labels = labelsText
        .split(RegExp(r'\r?\n'))
        .map((label) => label.trim())
        .where((label) => label.isNotEmpty)
        .toList(growable: false);

    if (!_labels.contains('no_hoja') || !_labels.contains('hoja_platano')) {
      throw StateError(
        'labels_validador.txt debe contener no_hoja y hoja_platano.',
      );
    }

    final configText =
        await rootBundle.loadString(AppConstants.leafValidatorConfigAsset);
    final config = jsonDecode(configText) as Map<String, dynamic>;

    final leafThreshold = _readDouble(
      config,
      const <String>['threshold_hoja', 'leaf_threshold', 'umbral_hoja'],
      AppConstants.defaultLeafThreshold,
    );
    final uncertainThreshold = _readDouble(
      config,
      const <String>[
        'threshold_incierto',
        'uncertain_threshold',
        'umbral_incierto',
      ],
      AppConstants.defaultUncertainLeafThreshold,
    );

    if (uncertainThreshold < 0 ||
        uncertainThreshold > 1 ||
        leafThreshold < 0 ||
        leafThreshold > 1 ||
        uncertainThreshold > leafThreshold) {
      throw StateError('Los umbrales del validador no son válidos.');
    }

    _interpreter =
        await Interpreter.fromAsset(AppConstants.leafValidatorModelAsset);

    final inputTensor = _interpreter!.getInputTensor(0);
    final outputTensor = _interpreter!.getOutputTensor(0);
    final inputShape = List<int>.from(inputTensor.shape);
    final outputShape = List<int>.from(outputTensor.shape);

    if (inputShape.length != 4 ||
        inputShape.first != 1 ||
        inputShape.last != 3) {
      throw StateError(
        'Entrada del validador no compatible: $inputShape. '
        'Se esperaba [1, alto, ancho, 3].',
      );
    }
    if (outputShape.length != 2 ||
        outputShape.first != 1 ||
        outputShape.last != _labels.length) {
      throw StateError(
        'Salida del validador no compatible: $outputShape para '
        '${_labels.length} etiquetas.',
      );
    }
    if (!inputTensor.type.toString().toLowerCase().contains('float32')) {
      throw StateError(
        'El validador debe tener entrada float32. Tipo: ${inputTensor.type}.',
      );
    }
    if (!outputTensor.type.toString().toLowerCase().contains('float32')) {
      throw StateError(
        'El validador debe tener salida float32. Tipo: ${outputTensor.type}.',
      );
    }

    _info = LeafValidatorInfo(
      inputShape: inputShape,
      outputShape: outputShape,
      labels: List<String>.unmodifiable(_labels),
      leafThreshold: leafThreshold,
      uncertainThreshold: uncertainThreshold,
    );
    return _info!;
  }

  Future<LeafValidation> validate(img.Image image) async {
    final info = await load();
    final input = ImageUtils.toFloatInput(
      image,
      width: info.inputShape[2],
      height: info.inputShape[1],
    );

    final output = <List<double>>[
      List<double>.filled(info.outputShape.last, 0.0, growable: false),
    ];
    _interpreter!.run(input, output);

    final probabilities = _asProbabilities(output.first);
    final noLeafIndex = _labels.indexOf('no_hoja');
    final leafIndex = _labels.indexOf('hoja_platano');

    return LeafValidation(
      probabilityNoLeaf: probabilities[noLeafIndex],
      probabilityLeaf: probabilities[leafIndex],
      leafThreshold: info.leafThreshold,
      uncertainThreshold: info.uncertainThreshold,
    );
  }

  double _readDouble(
    Map<String, dynamic> config,
    List<String> keys,
    double fallback,
  ) {
    for (final key in keys) {
      final value = config[key];
      if (value is num) {
        return value.toDouble();
      }
      if (value is String) {
        final parsed = double.tryParse(value);
        if (parsed != null) {
          return parsed;
        }
      }
    }
    return fallback;
  }

  List<double> _asProbabilities(List<double> scores) {
    if (scores.isEmpty || scores.any((value) => !value.isFinite)) {
      throw StateError('El validador devolvió una salida no válida.');
    }

    final sum = scores.fold<double>(0, (total, value) => total + value);
    final looksLikeProbabilities = scores.every(
          (value) => value >= 0 && value <= 1,
        ) &&
        sum > 0.90 &&
        sum < 1.10;

    if (looksLikeProbabilities) {
      return scores.map((value) => value / sum).toList(growable: false);
    }

    final maxScore = scores.reduce((a, b) => a > b ? a : b);
    final exponentials = scores
        .map((value) => math.exp(value - maxScore))
        .toList(growable: false);
    final expSum = exponentials.fold<double>(0, (total, value) => total + value);
    return exponentials
        .map((value) => value / expSum)
        .toList(growable: false);
  }

  void close() {
    _interpreter?.close();
    _interpreter = null;
    _info = null;
    _labels = const <String>[];
  }
}
