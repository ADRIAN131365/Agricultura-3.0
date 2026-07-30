import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/prediction.dart';
import '../models/scan_record.dart';
import '../utils/constants.dart';

class HistoryService {
  HistoryService._();

  static final HistoryService instance = HistoryService._();

  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  Future<List<ScanRecord>> getAll() async {
    final encoded = await _preferences.getStringList(AppConstants.historyKey) ??
        const <String>[];

    final records = <ScanRecord>[];
    for (final item in encoded) {
      try {
        final json = jsonDecode(item) as Map<String, dynamic>;
        records.add(ScanRecord.fromJson(json));
      } catch (_) {
        // Ignora entradas dañadas para conservar el resto del historial.
      }
    }

    records.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return records;
  }

  Future<ScanRecord> save({
    required String sourceImagePath,
    required Prediction prediction,
  }) async {
    final now = DateTime.now();
    final id = now.microsecondsSinceEpoch.toString();
    final storedImagePath = await _copyImage(sourceImagePath, id);
    final record = ScanRecord(
      id: id,
      imagePath: storedImagePath,
      prediction: prediction,
      createdAt: now,
    );

    final records = await getAll();
    records.insert(0, record);

    while (records.length > AppConstants.maxHistoryItems) {
      final removed = records.removeLast();
      await _deleteImageQuietly(removed.imagePath);
    }

    await _write(records);
    return record;
  }

  Future<void> delete(String id) async {
    final records = await getAll();
    final index = records.indexWhere((record) => record.id == id);
    if (index == -1) {
      return;
    }

    final removed = records.removeAt(index);
    await _deleteImageQuietly(removed.imagePath);
    await _write(records);
  }

  Future<void> clear() async {
    final records = await getAll();
    for (final record in records) {
      await _deleteImageQuietly(record.imagePath);
    }
    await _preferences.remove(AppConstants.historyKey);
  }

  Future<String> _copyImage(String sourcePath, String id) async {
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw FileSystemException('La imagen seleccionada ya no existe.', sourcePath);
    }

    final documents = await getApplicationDocumentsDirectory();
    final scansDirectory = Directory('${documents.path}/sigatoka_scans');
    await scansDirectory.create(recursive: true);

    final lowerPath = sourcePath.toLowerCase();
    final extension = lowerPath.endsWith('.png')
        ? '.png'
        : lowerPath.endsWith('.webp')
            ? '.webp'
            : '.jpg';
    final destination = File('${scansDirectory.path}/scan_$id$extension');
    await source.copy(destination.path);
    return destination.path;
  }

  Future<void> _deleteImageQuietly(String path) async {
    if (path.isEmpty) {
      return;
    }
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } on FileSystemException {
      // El historial sigue siendo utilizable aunque el sistema ya haya borrado la imagen.
    }
  }

  Future<void> _write(List<ScanRecord> records) async {
    final encoded = records
        .map((record) => jsonEncode(record.toJson()))
        .toList(growable: false);
    await _preferences.setStringList(AppConstants.historyKey, encoded);
  }
}
