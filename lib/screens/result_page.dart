import 'dart:io';

import 'package:flutter/material.dart';

import '../models/scan_record.dart';
import '../services/diagnosis_service.dart';
import '../utils/app_theme.dart';
import '../widgets/confidence_bar.dart';
import '../widgets/custom_button.dart';
import '../widgets/result_card.dart';

class ResultPage extends StatelessWidget {
  const ResultPage({required this.record, super.key});

  final ScanRecord record;

  Color _resultColor() {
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

  IconData _resultIcon() {
    switch (record.prediction.rawLabel.toLowerCase()) {
      case 'sano':
        return Icons.verified_rounded;
      case 'sigatoka_moderada':
        return Icons.warning_amber_rounded;
      case 'sigatoka_severa':
        return Icons.dangerous_rounded;
      default:
        return Icons.help_outline_rounded;
    }
  }

  String _formatDate(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year} · '
        '${two(date.hour)}:${two(date.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final resultColor = _resultColor();
    final imageFile = File(record.imagePath);
    final recommendations =
        DiagnosisService.recommendations(record.prediction.rawLabel);
    final sortedProbabilities = record.prediction.probabilities.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resultado del análisis'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    if (imageFile.existsSync())
                      Image.file(imageFile, fit: BoxFit.cover)
                    else
                      Container(
                        color: Theme.of(context).colorScheme.surfaceContainer,
                        alignment: Alignment.center,
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(Icons.broken_image_outlined, size: 52),
                            SizedBox(height: 8),
                            Text('La imagen ya no está disponible'),
                          ],
                        ),
                      ),
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            Color(0x08000000),
                            Color(0xB8000000),
                          ],
                          stops: <double>[0.45, 1.0],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 14,
                      top: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.66),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.view_in_ar_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                            SizedBox(width: 7),
                            Text(
                              'Vista aumentada',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 18,
                      right: 18,
                      bottom: 18,
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: resultColor,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _resultIcon(),
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  record.prediction.displayLabel,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  '${(record.prediction.confidence * 100).toStringAsFixed(1)} % de confianza',
                                  style: const TextStyle(
                                    color: Color(0xFFE8F5E9),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              _formatDate(record.createdAt),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 18),
            ResultCard(
              title: record.prediction.displayLabel,
              icon: _resultIcon(),
              iconColor: resultColor,
              child: ConfidenceBar(value: record.prediction.confidence),
            ),
            if (record.prediction.isLowConfidence) ...<Widget>[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(Icons.help_outline_rounded),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Resultado con confianza limitada. Tome otra fotografía '
                        'desde un ángulo diferente y compare ambos análisis.',
                        style: TextStyle(height: 1.35, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            ResultCard(
              title: 'Interpretación',
              icon: Icons.biotech_outlined,
              child: Text(
                DiagnosisService.diagnosis(record.prediction.rawLabel),
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      height: 1.45,
                    ),
              ),
            ),
            const SizedBox(height: 14),
            ResultCard(
              title: 'Recomendaciones',
              icon: Icons.agriculture_outlined,
              child: Column(
                children: <Widget>[
                  for (final recommendation in recommendations)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Padding(
                            padding: EdgeInsets.only(top: 3),
                            child: Icon(Icons.check_circle_outline, size: 19),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              recommendation,
                              style: const TextStyle(height: 1.35),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              child: ExpansionTile(
                leading: const Icon(Icons.bar_chart_rounded),
                title: const Text(
                  'Probabilidades por categoría',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                children: <Widget>[
                  for (final entry in sortedProbabilities)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: ConfidenceBar(
                        value: entry.value,
                        label: DiagnosisService.displayLabel(entry.key),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.tertiaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.info_outline_rounded),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Este resultado es una ayuda tecnológica y no reemplaza '
                      'la evaluación de un profesional agrícola.',
                      style: TextStyle(height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            CustomButton(
              label: 'Realizar otro análisis',
              icon: Icons.add_a_photo_outlined,
              onPressed: () {
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
            ),
          ],
        ),
      ),
    );
  }
}
