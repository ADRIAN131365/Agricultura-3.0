import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/classifier.dart';
import '../services/leaf_validator_service.dart';
import '../utils/constants.dart';
import '../widgets/custom_button.dart';
import 'augmented_scanner_page.dart';
import 'history_page.dart';
import 'scanner_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({required this.cameras, super.key});

  final List<CameraDescription> cameras;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ClassifierService _classifier = ClassifierService.instance;
  final LeafValidatorService _leafValidator = LeafValidatorService.instance;

  bool _loadingModel = true;
  String? _modelError;
  ModelInfo? _modelInfo;
  LeafValidatorInfo? _leafValidatorInfo;

  @override
  void initState() {
    super.initState();
    _loadModel();
  }

  Future<void> _loadModel() async {
    setState(() {
      _loadingModel = true;
      _modelError = null;
    });

    try {
      final leafInfo = await _leafValidator.load();
      final info = await _classifier.load();
      if (!mounted) {
        return;
      }
      setState(() {
        _leafValidatorInfo = leafInfo;
        _modelInfo = info;
        _loadingModel = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _modelError = error
            .toString()
            .replaceFirst('Exception: ', '')
            .replaceFirst('Bad state: ', '');
        _loadingModel = false;
      });
    }
  }

  bool get _modelReady => !_loadingModel && _modelError == null;

  Future<void> _openPicker(ImageSource source) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ScannerPage(
          source: source,
          classifier: _classifier,
          leafValidator: _leafValidator,
        ),
      ),
    );
  }

  Future<void> _openAugmentedScanner() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AugmentedScannerPage(
          cameras: widget.cameras,
          classifier: _classifier,
          leafValidator: _leafValidator,
        ),
      ),
    );
  }

  void _showAbout() {
    showAboutDialog(
      context: context,
      applicationName: AppConstants.appName,
      applicationVersion: '1.1.0',
      applicationIcon: Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.eco_rounded,
          color: Theme.of(context).colorScheme.primary,
          size: 34,
        ),
      ),
      children: const <Widget>[
        Text(
          'Aplicación offline con dos modelos TensorFlow Lite: primero valida '
          'que la fotografía contenga una hoja de plátano y después clasifica '
          'su estado como sano, Sigatoka moderada o Sigatoka severa.',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: <Widget>[
          IconButton(
            tooltip: 'Historial',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const HistoryPage(),
                ),
              );
            },
            icon: const Icon(Icons.history_rounded),
          ),
          IconButton(
            tooltip: 'Acerca de',
            onPressed: _showAbout,
            icon: const Icon(Icons.info_outline_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
          children: <Widget>[
            Container(
              padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    Theme.of(context).colorScheme.primary,
                    const Color(0xFF388E3C),
                  ],
                ),
                borderRadius: BorderRadius.circular(28),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    blurRadius: 24,
                    offset: Offset(0, 10),
                    color: Color(0x331B5E20),
                  ),
                ],
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.eco_rounded, color: Colors.white, size: 54),
                  SizedBox(height: 18),
                  Text(
                    'Detección inteligente\nde Sigatoka Negra',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 29,
                      height: 1.12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Analice hojas de plátano verde con cámara o galería, sin '
                    'necesidad de conexión a Internet.',
                    style: TextStyle(
                      color: Color(0xFFE8F5E9),
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _ModelStatusCard(
              loading: _loadingModel,
              error: _modelError,
              info: _modelInfo,
              leafInfo: _leafValidatorInfo,
              onRetry: _loadModel,
            ),
            const SizedBox(height: 22),
            Text(
              'Selecciona un modo de análisis',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 14),
            CustomButton(
              label: 'Escáner con resultado aumentado',
              icon: Icons.view_in_ar_rounded,
              onPressed: _modelReady && widget.cameras.isNotEmpty
                  ? _openAugmentedScanner
                  : null,
            ),
            if (widget.cameras.isEmpty) ...<Widget>[
              const SizedBox(height: 7),
              Text(
                'El escáner aumentado no está disponible porque no se detectó '
                'una cámara compatible.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            CustomButton(
              label: 'Tomar fotografía',
              icon: Icons.camera_alt_outlined,
              outlined: true,
              onPressed: _modelReady
                  ? () => _openPicker(ImageSource.camera)
                  : null,
            ),
            const SizedBox(height: 12),
            CustomButton(
              label: 'Seleccionar de galería',
              icon: Icons.photo_library_outlined,
              outlined: true,
              onPressed: _modelReady
                  ? () => _openPicker(ImageSource.gallery)
                  : null,
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(Icons.tips_and_updates_outlined),
                      SizedBox(width: 10),
                      Text(
                        'Para obtener un mejor resultado',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  SizedBox(height: 14),
                  _Tip(
                    text: 'Fotografía la hoja desde una distancia cómoda.',
                  ),
                  _Tip(
                    text: 'No necesitas un fondo especial ni llenar todo el cuadro.',
                  ),
                  _Tip(
                    text: 'Se aceptan hojas completas, parciales y con daño visible.',
                  ),
                  _Tip(
                    text: 'Las fotografías sin una hoja de plátano se rechazan como formato no válido.',
                  ),
                  _Tip(
                    text: 'Evita fotografías totalmente oscuras o demasiado lejanas.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Herramienta de apoyo. El diagnóstico definitivo debe realizarlo '
              'un profesional agrícola.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModelStatusCard extends StatelessWidget {
  const _ModelStatusCard({
    required this.loading,
    required this.error,
    required this.info,
    required this.leafInfo,
    required this.onRetry,
  });

  final bool loading;
  final String? error;
  final ModelInfo? info;
  final LeafValidatorInfo? leafInfo;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final hasError = error != null;
    final background = hasError
        ? Theme.of(context).colorScheme.errorContainer
        : Theme.of(context).colorScheme.secondaryContainer;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (loading)
            const SizedBox.square(
              dimension: 28,
              child: CircularProgressIndicator(strokeWidth: 3),
            )
          else
            Icon(
              hasError ? Icons.error_outline_rounded : Icons.verified_rounded,
              size: 30,
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  loading
                      ? 'Cargando modelo de IA…'
                      : hasError
                          ? 'Error al cargar el modelo'
                          : 'Modelo listo para analizar',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 5),
                if (hasError)
                  Text(error!, style: const TextStyle(height: 1.35))
                else if (info != null && leafInfo != null)
                  Text(
                    'Validador hoja/no hoja · Diagnóstico de '
                    '${info!.labels.length} categorías · '
                    'umbral ${(leafInfo!.leafThreshold * 100).toStringAsFixed(0)} %',
                  )
                else
                  const Text('La primera carga puede tardar unos segundos.'),
                if (hasError) ...<Widget>[
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Reintentar'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.check_circle_rounded,
            size: 19,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 9),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
