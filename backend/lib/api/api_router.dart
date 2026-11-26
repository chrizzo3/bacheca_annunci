import 'dart:convert';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:shelf/shelf.dart';
import 'package:shelf_multipart/shelf_multipart.dart';
import 'package:shelf_router/shelf_router.dart';

import '../models/annuncio.dart';
import '../models/azienda.dart';
import '../services/auth_service.dart';
import '../storage/data_store.dart';

class ApiRouter {
  static const int maxCvBytes = 10 * 1024 * 1024; // 10 MB
  static const Set<String> allowedCvExtensions = {'.pdf', '.doc', '.docx'};
  static final RegExp _emailRegex = RegExp(r'^[\w\-.]+@([\w\-]+\.)+[\w\-]{2,10}$');

  final DataStore _store;
  final AuthService _auth;

  ApiRouter({
    required DataStore store,
    required AuthService auth,
  })  : _store = store,
        _auth = auth;

  Handler get handler {
    final router = Router()
      ..get('/', _health)
      ..get('/api/health', _health)
      ..post('/api/auth/register', _register)
      ..post('/api/auth/login', _login)
      ..get('/api/annunci', _listAnnunci)
      ..get('/api/annunci/<id>', _getAnnuncioById)
      ..post('/api/annunci', _createAnnuncio)
      ..get('/api/azienda/annunci', _listAnnunciAzienda)
      ..get('/api/annunci/<id>/candidature', _listCandidaturePerAnnuncio)
      ..post('/api/annunci/<id>/candidature', _createCandidatura)
      ..get('/api/candidature/<id>/cv', _downloadCv);

    final pipeline = const Pipeline()
        .addMiddleware(logRequests())
        .addMiddleware(_corsMiddleware())
        .addHandler(router.call);

    return pipeline;
  }

  // --- MIDDLEWARE ---

  Middleware _corsMiddleware() {
    const corsHeaders = {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
      'Access-Control-Allow-Headers': 'Origin, Content-Type, Accept, Authorization',
      'Access-Control-Expose-Headers': 'Content-Disposition, Content-Length',
    };

    return (Handler innerHandler) {
      return (Request request) async {
        if (request.method == 'OPTIONS') {
          return Response.ok('', headers: corsHeaders);
        }
        final response = await innerHandler(request);
        return response.change(headers: corsHeaders);
      };
    };
  }

  // --- AUTH HELPER ---

  AziendaRecord? _authenticate(Request request) {
    final authHeader = request.headers['authorization'];
    if (authHeader == null || !authHeader.toLowerCase().startsWith('bearer ')) {
      return null;
    }
    final token = authHeader.substring(7).trim();
    if (token.isEmpty) return null;

    final payload = _auth.verifyToken(token);
    if (payload == null) return null;

    return _store.findAziendaById(payload.aziendaId);
  }

  // --- ROUTE HANDLERS ---

  Response _health(Request request) {
    return _jsonResponse(200, {
      'status': 'ok',
      'service': 'bacheca_annunci_backend',
      'timestamp': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<Response> _register(Request request) async {
    final body = await _readJsonBody(request);
    if (body == null) {
      return _errorResponse(400, 'Corpo della richiesta JSON non valido');
    }

    final nome = (body['nome'] as String?)?.trim() ?? '';
    final email = (body['email'] as String?)?.trim().toLowerCase() ?? '';
    final password = (body['password'] as String?) ?? '';

    if (nome.isEmpty) {
      return _errorResponse(400, 'Il nome dell\'azienda è obbligatorio');
    }
    if (email.isEmpty || !_emailRegex.hasMatch(email)) {
      return _errorResponse(400, 'Inserisci un indirizzo email valido');
    }
    if (password.length < 6) {
      return _errorResponse(
        400,
        'La password deve contenere almeno 6 caratteri',
      );
    }

    if (_store.findAziendaByEmail(email) != null) {
      return _errorResponse(
        409,
        'Esiste già un account registrato con questa email',
      );
    }

    final salt = AuthService.generateSalt();
    final hash = AuthService.hashPassword(password, salt);
    final azienda = await _store.createAzienda(
      nome: nome,
      email: email,
      passwordSalt: salt,
      passwordHash: hash,
    );

    return _jsonResponse(201, {
      'message': 'Registrazione completata con successo',
      'azienda': azienda.toPublicJson(),
    });
  }

  Future<Response> _login(Request request) async {
    final body = await _readJsonBody(request);
    if (body == null) {
      return _errorResponse(400, 'Corpo della richiesta JSON non valido');
    }

    final email = (body['email'] as String?)?.trim().toLowerCase() ?? '';
    final password = (body['password'] as String?) ?? '';

    if (email.isEmpty || password.isEmpty) {
      return _errorResponse(400, 'Email e password sono obbligatorie');
    }

    final azienda = _store.findAziendaByEmail(email);
    if (azienda == null ||
        !AuthService.verifyPassword(
          password,
          azienda.passwordSalt,
          azienda.passwordHash,
        )) {
      return _errorResponse(401, 'Credenziali non valide');
    }

    final token = _auth.createToken(azienda);
    return _jsonResponse(200, {
      'token': token,
      'azienda': azienda.toPublicJson(),
    });
  }

  Response _listAnnunci(Request request) {
    final items = _store.listAnnunci().map(_enrichAnnuncio).toList();
    return _jsonResponse(200, items);
  }

  Response _getAnnuncioById(Request request, String rawId) {
    final id = int.tryParse(rawId);
    if (id == null) {
      return _errorResponse(400, 'ID annuncio non valido');
    }

    final annuncio = _store.findAnnuncioById(id);
    if (annuncio == null) {
      return _errorResponse(404, 'Annuncio non trovato');
    }

    return _jsonResponse(200, _enrichAnnuncio(annuncio));
  }

  Future<Response> _createAnnuncio(Request request) async {
    final azienda = _authenticate(request);
    if (azienda == null) {
      return _errorResponse(401, 'Autenticazione richiesta');
    }

    final body = await _readJsonBody(request);
    if (body == null) {
      return _errorResponse(400, 'Corpo della richiesta JSON non valido');
    }

    final titolo = (body['titolo'] as String?)?.trim() ?? '';
    final descrizione = (body['descrizione'] as String?)?.trim() ?? '';
    final luogo = (body['luogo'] as String?)?.trim() ?? '';
    final tipoContratto = ((body['tipoContratto'] ?? body['tipo_contratto']) as String?)?.trim() ?? '';

    if (titolo.isEmpty) {
      return _errorResponse(400, 'Il titolo dell\'annuncio è obbligatorio');
    }
    if (descrizione.isEmpty) {
      return _errorResponse(400, 'La descrizione dell\'annuncio è obbligatoria');
    }

    final annuncio = await _store.createAnnuncio(
      titolo: titolo,
      descrizione: descrizione,
      luogo: luogo,
      tipoContratto: tipoContratto,
      aziendaId: azienda.id,
    );

    return _jsonResponse(201, {
      'message': 'Annuncio pubblicato con successo',
      'annuncio': _enrichAnnuncio(annuncio),
    });
  }

  Response _listAnnunciAzienda(Request request) {
    final azienda = _authenticate(request);
    if (azienda == null) {
      return _errorResponse(401, 'Autenticazione richiesta');
    }

    final items = _store
        .listAnnunciByAzienda(azienda.id)
        .map(_enrichAnnuncio)
        .toList();
    return _jsonResponse(200, items);
  }

  Response _listCandidaturePerAnnuncio(Request request, String rawId) {
    final azienda = _authenticate(request);
    if (azienda == null) {
      return _errorResponse(401, 'Autenticazione richiesta');
    }

    final annuncioId = int.tryParse(rawId);
    if (annuncioId == null) {
      return _errorResponse(400, 'ID annuncio non valido');
    }

    final annuncio = _store.findAnnuncioById(annuncioId);
    if (annuncio == null) {
      return _errorResponse(404, 'Annuncio non trovato');
    }
    if (annuncio.aziendaId != azienda.id) {
      return _errorResponse(
        403,
        'Non sei autorizzato a consultare le candidature di questo annuncio',
      );
    }

    final candidature = _store
        .listCandidatureByAnnuncio(annuncioId)
        .map((c) => c.toPublicJson())
        .toList();
    return _jsonResponse(200, candidature);
  }

  Future<Response> _createCandidatura(Request request, String rawId) async {
    final azienda = _authenticate(request);
    if (azienda != null) {
      return _errorResponse(
        403,
        'Le aziende autenticate non possono candidarsi agli annunci',
      );
    }

    final annuncioId = int.tryParse(rawId);
    if (annuncioId == null) {
      return _errorResponse(400, 'ID annuncio non valido');
    }

    final annuncio = _store.findAnnuncioById(annuncioId);
    if (annuncio == null) {
      return _errorResponse(404, 'Annuncio non trovato');
    }

    final form = request.formData();
    if (form == null) {
      return _errorResponse(
        400,
        'La candidatura deve essere inviata come multipart/form-data',
      );
    }

    String nome = '';
    String cognome = '';
    String email = '';
    String? cvFileName;
    Uint8List? cvBytes;

    try {
      await for (final data in form.formData) {
        switch (data.name) {
          case 'nome':
            nome = (await data.part.readString()).trim();
          case 'cognome':
            cognome = (await data.part.readString()).trim();
          case 'email':
            email = (await data.part.readString()).trim().toLowerCase();
          case 'curriculum':
            cvFileName = data.filename ?? 'curriculum.pdf';
            cvBytes = await data.part.readBytes();
          default:
            await data.part.drain<void>();
        }
      }
    } catch (e) {
      return _errorResponse(400, 'Errore nella lettura dei dati inviati');
    }

    if (nome.isEmpty) {
      return _errorResponse(400, 'Il nome è obbligatorio');
    }
    if (cognome.isEmpty) {
      return _errorResponse(400, 'Il cognome è obbligatorio');
    }
    if (email.isEmpty || !_emailRegex.hasMatch(email)) {
      return _errorResponse(400, 'Inserisci un indirizzo email valido');
    }
    if (cvBytes == null || cvBytes.isEmpty || cvFileName == null) {
      return _errorResponse(400, 'Il file del curriculum è obbligatorio');
    }
    if (cvBytes.length > maxCvBytes) {
      return _errorResponse(
        413,
        'Il file del curriculum supera la dimensione massima di 10 MB',
      );
    }

    final ext = p.extension(cvFileName).toLowerCase();
    if (ext.isNotEmpty && !allowedCvExtensions.contains(ext)) {
      return _errorResponse(
        400,
        'Formato file non supportato. Allega un file PDF, DOC o DOCX',
      );
    }

    final candidatura = await _store.createCandidatura(
      annuncioId: annuncioId,
      nome: nome,
      cognome: cognome,
      email: email,
      cvOriginalFileName: cvFileName,
      cvBytes: cvBytes,
    );

    return _jsonResponse(201, {
      'message': 'Candidatura inviata con successo',
      'candidatura': candidatura.toPublicJson(),
    });
  }

  Future<Response> _downloadCv(Request request, String rawId) async {
    final id = int.tryParse(rawId);
    if (id == null) {
      return _errorResponse(400, 'ID candidatura non valido');
    }

    final candidatura = _store.findCandidaturaById(id);
    if (candidatura == null) {
      return _errorResponse(404, 'Candidatura non trovata');
    }

    final tokenParam = request.url.queryParameters['t'];
    final hasValidDownloadToken = tokenParam != null &&
        AuthService.constantTimeEquals(tokenParam, candidatura.downloadToken);

    var isAuthorizedOwner = false;
    if (!hasValidDownloadToken) {
      final azienda = _authenticate(request);
      if (azienda != null) {
        final annuncio = _store.findAnnuncioById(candidatura.annuncioId);
        if (annuncio != null && annuncio.aziendaId == azienda.id) {
          isAuthorizedOwner = true;
        }
      }
    }

    if (!hasValidDownloadToken && !isAuthorizedOwner) {
      return _errorResponse(401, 'Accesso non autorizzato al curriculum');
    }

    final file = _store.getCvFile(candidatura);
    if (!file.existsSync()) {
      return _errorResponse(404, 'File del curriculum non trovato sul server');
    }

    final bytes = await file.readAsBytes();
    final safeDispositionName = candidatura.cvNomeFile.replaceAll('"', '');

    return Response.ok(
      bytes,
      headers: {
        'Content-Type': candidatura.cvMimeType,
        'Content-Length': bytes.length.toString(),
        'Content-Disposition': 'inline; filename="$safeDispositionName"',
      },
    );
  }

  // --- HELPERS ---

  Map<String, dynamic> _enrichAnnuncio(AnnuncioRecord annuncio) {
    final azienda = _store.findAziendaById(annuncio.aziendaId);
    final candidatureCount = _store.countCandidatureForAnnuncio(annuncio.id);
    return annuncio.toPublicJson(
      aziendaNome: azienda?.nome ?? 'Azienda',
      candidatureCount: candidatureCount,
    );
  }

  Future<Map<String, dynamic>?> _readJsonBody(Request request) async {
    try {
      final raw = await request.readAsString();
      if (raw.trim().isEmpty) return {};
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      return null;
    } catch (_) {
      return null;
    }
  }

  Response _jsonResponse(int statusCode, Object body) {
    return Response(
      statusCode,
      body: jsonEncode(body),
      headers: {'Content-Type': 'application/json; charset=utf-8'},
    );
  }

  Response _errorResponse(int statusCode, String message) {
    return _jsonResponse(statusCode, {'message': message});
  }
}
