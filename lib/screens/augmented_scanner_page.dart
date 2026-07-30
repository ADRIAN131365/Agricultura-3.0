import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../models/scan_record.dart';
import '../services/classifier.dart';
import '../services/history_service.dart';
import '../services/image_utils.dart';
import '../services/image_validator.dart';
import '../services/leaf_validator_service.dart';
import '../utils/app_theme.dart';
import '../widgets/custom_button.dart';
import 'result_page.dart';

class AugmentedScannerPage extends StatefulWidget {
  const AugmentedScannerPage({
    required this.cameras,
    required this.classifier,
    required this.leafValidator,
    super.key,
  });

  final List<CameraDescription> cameras;
  final ClassifierService classifier;
  final LeafValidatorService leafValidator;

  @override
  State<AugmentedScannerPage> createState() => _AugmentedScannerPageState();
}

class _AugmentedScannerPageState extends State<AugmentedScannerPage>
    with WidgetsBindingObserver {
  final ImageValidator _validator = const ImageValidator();

  CameraController? _controller;
  Future<void>? _initializeFuture;
  bool _analyzing = false;
  String? _errorMessage;
  ScanRecord? _record;
  String? _capturedPath;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
  }

  CameraDescription? get _preferredCamera {
    if (widget.cameras.isEmpty) {
      return null;
    }
    for (final camera in widget.cameras) {
      if (camera.lensDirection == CameraLensDirection.back) {
        return camera;
      }
    }
    return widget.cameras.first;
  }

  void _initializeCamera() {
    final camera = _preferredCamera;
    if (camera == null) {
      setState(() {
        _errorMessage = 'No se encontró una cámara disponible en el dispositivo.';
      });
      return;
    }

    final oldController = _controller;
    _controller = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
    );
    _initializeFuture = _controller!.initialize();
    oldController?.dispose();

    _initializeFuture!.then((_) {
      if (mounted) {
        setState(() => _errorMessage = null);
      }
    }).catchError((Object error) {
      if (mounted) {
        setState(() => _errorMessage = _cameraError(error));
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive) {
      controller.dispose();
      _controller = null;
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _captureAndAnalyze() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        controller.value.isTakingPicture ||
        _analyzing) {
      return;
    }

    setState(() {
      _analyzing = true;
      _errorMessage = null;
      _record = null;
      _capturedPath = null;
    });

    try {
      await _initializeFuture!;
      final picture = await controller.takePicture();
      _capturedPath = picture.path;

      final bytes = await File(picture.path).readAsBytes();
      final decoded = ImageUtils.decode(bytes);
      if (decoded == null) {
        throw const FormatException('No se pudo interpretar la fotografía.');
      }

      final validation = _validator.validate(decoded);
      if (!validation.isValid) {
        setState(() {
          _errorMessage = validation.reasons.join('\n');
          _analyzing = false;
        });
        return;
      }

      final leafValidation = await widget.leafValidator.validate(decoded);
      if (!leafValidation.isLeaf) {
        setState(() {
          _errorMessage = leafValidation.message;
          _analyzing = false;
        });
        return;
      }

      final prediction = await widget.classifier.classify(decoded);
      final record = await HistoryService.instance.save(
        sourceImagePath: picture.path,
        prediction: prediction,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _record = record;
        _capturedPath = record.imagePath;
        _analyzing = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = _cameraError(error);
        _analyzing = false;
      });
    }
  }

  String _cameraError(Object error) {
    final text = error.toString();
    if (text.contains('CameraAccessDenied') ||
        text.contains('camera_access_denied')) {
      return 'No se concedió permiso para usar la cámara. Habilítelo desde '
          'Configuración > Aplicaciones > Sigatoka IA > Permisos.';
    }
    return text
        .replaceFirst('CameraException(', '')
        .replaceFirst('Exception: ', '')
        .replaceFirst('FormatException: ', '')
        .replaceFirst('Bad state: ', '');
  }

  void _reset() {
    setState(() {
      _record = null;
      _capturedPath = null;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          _buildCameraOrCapture(),
          const _ScanningFrame(),
          Positioned(
            left: 16,
            right: 16,
            top: MediaQuery.paddingOf(context).top + 8,
            child: Row(
              children: <Widget>[
                IconButton.filledTonal(
                  tooltip: 'Volver',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.60),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      children: <Widget>[
                        Icon(
                          Icons.view_in_ar_rounded,
                          color: Colors.white,
                          size: 21,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Escáner con resultado aumentado',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_analyzing)
            Container(
              color: Colors.black.withValues(alpha: 0.52),
              alignment: Alignment.center,
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  CircularProgressIndicator(color: Colors.white),
                  SizedBox(height: 16),
                  Text(
                    'Validando hoja y ejecutando IA…',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          if (_record != null) _ResultOverlay(record: _record!),
          if (_errorMessage != null && !_analyzing)
            Positioned(
              left: 16,
              right: 16,
              bottom: 124,
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(Icons.error_outline_rounded),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            left: 16,
            right: 16,
            bottom: MediaQuery.paddingOf(context).bottom + 18,
            child: _buildBottomControls(),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraOrCapture() {
    if (_capturedPath != null) {
      return Image.file(
        File(_capturedPath!),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const ColoredBox(color: Colors.black),
      );
    }

    if (_errorMessage != null && _controller == null) {
      return const ColoredBox(color: Colors.black);
    }

    final controller = _controller;
    final initializeFuture = _initializeFuture;
    if (controller == null || initializeFuture == null) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    return FutureBuilder<void>(
      future: initializeFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            controller.value.isInitialized) {
          return Center(child: CameraPreview(controller));
        }
        if (snapshot.hasError) {
          return const ColoredBox(color: Colors.black);
        }
        return const Center(
          child: CircularProgressIndicator(color: Colors.white),
        );
      },
    );
  }

  Widget _buildBottomControls() {
    if (_record != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          CustomButton(
            label: 'Ver diagnóstico completo',
            icon: Icons.assignment_outlined,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ResultPage(record: _record!),
                ),
              );
            },
          ),
          const SizedBox(height: 9),
          CustomButton(
            label: 'Escanear otra hoja',
            icon: Icons.refresh_rounded,
            outlined: true,
            onPressed: _reset,
          ),
        ],
      );
    }

    if (_errorMessage != null && _controller == null) {
      return CustomButton(
        label: 'Reintentar cámara',
        icon: Icons.refresh_rounded,
        onPressed: _initializeCamera,
      );
    }

    return FilledButton.icon(
      onPressed: _analyzing ? null : _captureAndAnalyze,
      icon: const Icon(Icons.center_focus_strong_rounded),
      label: Text(
        _errorMessage == null ? 'Capturar y analizar' : 'Intentar nuevamente',
      ),
    );
  }
}

class _ScanningFrame extends StatelessWidget {
  const _ScanningFrame();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: FractionallySizedBox(
          widthFactor: 0.92,
          heightFactor: 0.68,
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white, width: 2),
              borderRadius: BorderRadius.circular(28),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 10,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultOverlay extends StatelessWidget {
  const _ResultOverlay({required this.record});

  final ScanRecord record;

  Color _color() {
    switch (record.prediction.rawLabel.toLowerCase()) {
      case 'sano':
        return AppTheme.primary;
      case 'sigatoka_moderada':
        return AppTheme.moderate;
      case 'sigatoka_severa':
        return AppTheme.severe;
      default:
        return Colors.blueGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 24,
      right: 24,
      top: MediaQuery.sizeOf(context).height * 0.24,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _color().withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.eco_rounded, color: Colors.white, size: 36),
            const SizedBox(height: 8),
            Text(
              record.prediction.displayLabel.toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 23,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${(record.prediction.confidence * 100).toStringAsFixed(1)} % de confianza',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
