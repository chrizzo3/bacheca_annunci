import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;

import '../models/annuncio.dart';
import '../models/azienda.dart';
import '../models/candidatura.dart';
import '../services/auth_service.dart';

class DataStore {
  final Directory dataDir;
  late final Directory _uploadsDir;
  late final File _dbFile;

  late String _jwtSecret;
  int _nextAziendaId = 1;
  int _nextAnnuncioId = 1;
  int _nextCandidaturaId = 1;

  final List<AziendaRecord> _aziende = [];
  final List<AnnuncioRecord> _annunci = [];
  final List<CandidaturaRecord> _candidature = [];

  Future<void> _writeQueue = Future.value();

  DataStore(String dataDirPath) : dataDir = Directory(dataDirPath) {
    _uploadsDir = Directory(p.join(dataDir.path, 'uploads'));
    _dbFile = File(p.join(dataDir.path, 'db.json'));
  }

  String get jwtSecret => _jwtSecret;

  Future<void> init() async {
    if (!dataDir.existsSync()) {
      dataDir.createSync(recursive: true);
    }
    if (!_uploadsDir.existsSync()) {
      _uploadsDir.createSync(recursive: true);
    }

    if (_dbFile.existsSync()) {
      final raw = await _dbFile.readAsString();
      if (raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _jwtSecret = (decoded['jwtSecret'] as String?) ??
            AuthService.generateRandomToken(32);
        _nextAziendaId = (decoded['nextAziendaId'] as int?) ?? 1;
        _nextAnnuncioId = (decoded['nextAnnuncioId'] as int?) ?? 1;
        _nextCandidaturaId = (decoded['nextCandidaturaId'] as int?) ?? 1;

        _aziende
          ..clear()
          ..addAll(
            ((decoded['aziende'] as List<dynamic>?) ?? const [])
                .cast<Map<String, dynamic>>()
                .map(AziendaRecord.fromStorageJson),
          );
        _annunci
          ..clear()
          ..addAll(
            ((decoded['annunci'] as List<dynamic>?) ?? const [])
                .cast<Map<String, dynamic>>()
                .map(AnnuncioRecord.fromStorageJson),
          );
        _candidature
          ..clear()
          ..addAll(
            ((decoded['candidature'] as List<dynamic>?) ?? const [])
                .cast<Map<String, dynamic>>()
                .map(CandidaturaRecord.fromStorageJson),
          );
        return;
      }
    }

    _jwtSecret = AuthService.generateRandomToken(32);
    await _persist();
  }

  Future<void> _persist() {
    _writeQueue = _writeQueue.then((_) async {
      final payload = const JsonEncoder.withIndent('  ').convert({
        'jwtSecret': _jwtSecret,
        'nextAziendaId': _nextAziendaId,
        'nextAnnuncioId': _nextAnnuncioId,
        'nextCandidaturaId': _nextCandidaturaId,
        'aziende': _aziende.map((a) => a.toStorageJson()).toList(),
        'annunci': _annunci.map((a) => a.toStorageJson()).toList(),
        'candidature': _candidature.map((c) => c.toStorageJson()).toList(),
      });

      final tempFile = File('${_dbFile.path}.tmp');
      await tempFile.writeAsString(payload, flush: true);
      await tempFile.rename(_dbFile.path);
    });
    return _writeQueue;
  }

  // --- AZIENDE ---

  AziendaRecord? findAziendaByEmail(String email) {
    final normalized = email.trim().toLowerCase();
    for (final a in _aziende) {
      if (a.email.toLowerCase() == normalized) return a;
    }
    return null;
  }

  AziendaRecord? findAziendaById(int id) {
    for (final a in _aziende) {
      if (a.id == id) return a;
    }
    return null;
  }

  Future<AziendaRecord> createAzienda({
    required String nome,
    required String email,
    required String passwordSalt,
    required String passwordHash,
  }) async {
    final record = AziendaRecord(
      id: _nextAziendaId++,
      nome: nome.trim(),
      email: email.trim().toLowerCase(),
      passwordSalt: passwordSalt,
      passwordHash: passwordHash,
      createdAt: DateTime.now().toUtc(),
    );
    _aziende.add(record);
    await _persist();
    return record;
  }

  // --- ANNUNCI ---

  List<AnnuncioRecord> listAnnunci() {
    final sorted = List<AnnuncioRecord>.from(_annunci)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sorted;
  }

  List<AnnuncioRecord> listAnnunciByAzienda(int aziendaId) {
    final filtered = _annunci.where((a) => a.aziendaId == aziendaId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return filtered;
  }

  AnnuncioRecord? findAnnuncioById(int id) {
    for (final a in _annunci) {
      if (a.id == id) return a;
    }
    return null;
  }

  Future<AnnuncioRecord> createAnnuncio({
    required String titolo,
    required String descrizione,
    required String luogo,
    required String tipoContratto,
    required int aziendaId,
  }) async {
    final record = AnnuncioRecord(
      id: _nextAnnuncioId++,
      titolo: titolo.trim(),
      descrizione: descrizione.trim(),
      luogo: luogo.trim(),
      tipoContratto: tipoContratto.trim(),
      aziendaId: aziendaId,
      createdAt: DateTime.now().toUtc(),
    );
    _annunci.add(record);
    await _persist();
    return record;
  }

  int countCandidatureForAnnuncio(int annuncioId) {
    var count = 0;
    for (final c in _candidature) {
      if (c.annuncioId == annuncioId) count++;
    }
    return count;
  }

  // --- CANDIDATURE ---

  List<CandidaturaRecord> listCandidatureByAnnuncio(int annuncioId) {
    final filtered = _candidature
        .where((c) => c.annuncioId == annuncioId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return filtered;
  }

  CandidaturaRecord? findCandidaturaById(int id) {
    for (final c in _candidature) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<CandidaturaRecord> createCandidatura({
    required int annuncioId,
    required String nome,
    required String cognome,
    required String email,
    required String cvOriginalFileName,
    required Uint8List cvBytes,
  }) async {
    final id = _nextCandidaturaId++;
    final safeOriginalName = _sanitizeFileName(cvOriginalFileName);
    final randomSuffix = AuthService.generateRandomToken(8);
    final storedFileName = '${id}_${randomSuffix}_$safeOriginalName';
    final downloadToken = AuthService.generateRandomToken(24);
    final mimeType = lookupMimeType(safeOriginalName, headerBytes: cvBytes) ??
        _fallbackMimeType(safeOriginalName);

    final targetFile = File(p.join(_uploadsDir.path, storedFileName));
    await targetFile.writeAsBytes(cvBytes, flush: true);

    final record = CandidaturaRecord(
      id: id,
      annuncioId: annuncioId,
      nome: nome.trim(),
      cognome: cognome.trim(),
      email: email.trim().toLowerCase(),
      cvStoredFileName: storedFileName,
      cvNomeFile: safeOriginalName,
      cvMimeType: mimeType,
      downloadToken: downloadToken,
      createdAt: DateTime.now().toUtc(),
    );
    _candidature.add(record);
    await _persist();
    return record;
  }

  File getCvFile(CandidaturaRecord candidatura) {
    return File(p.join(_uploadsDir.path, candidatura.cvStoredFileName));
  }

  static String _sanitizeFileName(String raw) {
    final base = p.basename(raw).trim();
    final cleaned = base.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    if (cleaned.isEmpty || cleaned == '.' || cleaned == '..') {
      return 'curriculum.pdf';
    }
    return cleaned;
  }

  static String _fallbackMimeType(String fileName) {
    final ext = p.extension(fileName).toLowerCase();
    switch (ext) {
      case '.pdf':
        return 'application/pdf';
      case '.doc':
        return 'application/msword';
      case '.docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      default:
        return 'application/octet-stream';
    }
  }
}
