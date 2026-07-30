import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/leaf_validation.dart';
import '../models/validation_result.dart';
import '../services/classifier.dart';
import '../services/history_service.dart';
import '../services/image_utils.dart';
import '../services/image_validator.dart';
import '../services/leaf_validator_service.dart';
import '../widgets/custom_button.dart';
import 'result_page.dart';

enum ScanStage {
  selecting,
  decoding,
  validating,
  checkingLeaf,
  classifying,
  saving,
  invalid,
  error,
}

class ScannerPage extends StatefulWidget {
  const ScannerPage({
    required this.source,
    required this.classifier,
    required this.leafValidator,
    super.key,
  });

  final ImageSource source;
  final ClassifierService classifier;
  final LeafValidatorService leafValidator;

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  final ImagePicker _picker = ImagePicker();
  final ImageValidator _validator = const ImageValidator();

  ScanStage _stage = ScanStage.selecting;
  String? _selectedPath;
  String? _errorMessage;
  ValidationResult? _validation;
  LeafValidation? _leafValidation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    if (!mounted) {
      return;
    }

    setState(() {
      _stage = ScanStage.selecting;
      _errorMessage = null;
      _validation = null;
      _leafValidation = null;
    });

    try {
      final file = await _picker.pickImage(
        source: widget.source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 92,
        requestFullMetadata: false,
      );

      if (file == null) {
        if (mounted) {
          Navigator.of(context).pop();
        }
        return;
      }

      _selectedPath = file.path;
      if (mounted) {
        setState(() => _stage = ScanStage.decoding);
      }

      final bytes = await File(file.path).readAsBytes();
      final decoded = ImageUtils.decode(bytes);
      if (decoded == null) {
        throw const FormatException(
          'El archivo seleccionado no es una imagen compatible.',
        );
      }

      if (mounted) {
        setState(() => _stage = ScanStage.validating);
      }
      final validation = _validator.validate(decoded);
      _validation = validation;
      if (!validation.isValid) {
        if (mounted) {
          setState(() => _stage = ScanStage.invalid);
        }
        return;
      }

      if (mounted) {
        setState(() => _stage = ScanStage.checkingLeaf);
      }
      final leafValidation = await widget.leafValidator.validate(decoded);
      _leafValidation = leafValidation;
      if (!leafValidation.isLeaf) {
        if (mounted) {
          setState(() {
            _errorMessage = leafValidation.message;
            _stage = ScanStage.invalid;
          });
        }
        return;
      }

      if (mounted) {
        setState(() => _stage = ScanStage.classifying);
      }
      final prediction = await widget.classifier.classify(decoded);

      if (mounted) {
        setState(() => _stage = ScanStage.saving);
      }
      final record = await HistoryService.instance.save(
        sourceImagePath: file.path,
        prediction: prediction,
      );

      if (!mounted) {
        return;
      }
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ResultPage(record: record),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = _friendlyError(error);
        _stage = ScanStage.error;
      });
    }
  }

  String _friendlyError(Object error) {
    final text = error.toString();
    if (text.contains('camera_access_denied') ||
        text.contains('CameraAccessDenied')) {
      return 'No se concedió permiso para usar la cámara. Active el permiso '
          'desde la configuración de Android.';
    }
    if (text.contains('photo_access_denied')) {
      return 'No se concedió acceso a las fotografías.';
    }
    return text
        .replaceFirst('Exception: ', '')
        .replaceFirst('FormatException: ', '')
        .replaceFirst('Bad state: ', '');
  }

  String get _stageTitle {
    switch (_stage) {
      case ScanStage.selecting:
        return widget.source == ImageSource.camera
            ? 'Abriendo cámara…'
            : 'Abriendo galería…';
      case ScanStage.decoding:
        return 'Preparando imagen…';
      case ScanStage.validating:
        return 'Comprobando que la imagen pueda procesarse…';
      case ScanStage.checkingLeaf:
        return 'Verificando que sea una hoja de plátano…';
      case ScanStage.classifying:
        return 'Diagnosticando el estado de la hoja…';
      case ScanStage.saving:
        return 'Guardando resultado…';
      case ScanStage.invalid:
        return _leafValidation == null
            ? 'Imagen no procesable'
            : 'Formato no válido';
      case ScanStage.error:
        return 'No se pudo completar el análisis';
    }
  }

  double? get _progress {
    switch (_stage) {
      case ScanStage.selecting:
        return 0.15;
      case ScanStage.decoding:
        return 0.35;
      case ScanStage.validating:
        return 0.45;
      case ScanStage.checkingLeaf:
        return 0.66;
      case ScanStage.classifying:
        return 0.84;
      case ScanStage.saving:
        return 0.96;
      case ScanStage.invalid:
      case ScanStage.error:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFailure =
        _stage == ScanStage.invalid || _stage == ScanStage.error;

    return Scaffold(
      appBar: AppBar(title: const Text('Analizar hoja')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
          children: <Widget>[
            if (_selectedPath != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: Image.file(
                    File(_selectedPath!),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: Theme.of(context).colorScheme.surfaceContainer,
                      child: const Icon(Icons.broken_image_outlined, size: 52),
                    ),
                  ),
                ),
              )
            else
              Container(
                height: 230,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Icon(
                  widget.source == ImageSource.camera
                      ? Icons.camera_alt_outlined
                      : Icons.photo_library_outlined,
                  size: 76,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            const SizedBox(height: 24),
            Icon(
              isFailure ? Icons.error_outline_rounded : Icons.eco_rounded,
              size: 50,
              color: isFailure
                  ? Theme.of(context).colorScheme.error
                  : Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              _stageTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 12),
            if (_progress != null) ...<Widget>[
              LinearProgressIndicator(value: _progress),
              const SizedBox(height: 12),
              const Text(
                'El análisis se realiza completamente en el dispositivo.',
                textAlign: TextAlign.center,
              ),
            ],
            if (isFailure) ...<Widget>[
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (_errorMessage != null)
                      Text(
                        _errorMessage!,
                        style: const TextStyle(height: 1.4),
                      ),
                    if (_validation != null &&
                        _validation!.reasons.isNotEmpty) ...<Widget>[
                      for (final reason in _validation!.reasons)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Icon(Icons.close_rounded, size: 18),
                              const SizedBox(width: 8),
                              Expanded(child: Text(reason)),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              CustomButton(
                label: 'Intentar nuevamente',
                icon: Icons.refresh_rounded,
                onPressed: _start,
              ),
              const SizedBox(height: 10),
              CustomButton(
                label: 'Volver al inicio',
                icon: Icons.home_outlined,
                outlined: true,
                onPressed: () {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
