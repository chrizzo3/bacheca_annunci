import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/azienda.dart';
import '../models/annuncio.dart';
import '../models/candidatura.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  static const String _defaultUrlKey = 'server_base_url';
  static const String _tokenKey = 'auth_token';
  static const String _aziendaKey = 'auth_azienda';

  String _baseUrl = 'http://10.0.2.2:3000';
  String? _token;
  Azienda? _currentAzienda;

  String get baseUrl => _baseUrl;
  String? get token => _token;
  Azienda? get currentAzienda => _currentAzienda;
  bool get isLoggedIn => _token != null && _currentAzienda != null;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();

    // Choose sensible default based on platform
    String defaultHost = 'http://10.0.2.2:3000';
    if (kIsWeb || Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
      defaultHost = 'http://localhost:3000';
    }

    _baseUrl = prefs.getString(_defaultUrlKey) ?? defaultHost;
    _token = prefs.getString(_tokenKey);
    final aziendaJson = prefs.getString(_aziendaKey);
    if (aziendaJson != null) {
      try {
        _currentAzienda = Azienda.fromJson(jsonDecode(aziendaJson));
      } catch (e) {
        _currentAzienda = null;
      }
    }
  }

  Future<void> setBaseUrl(String url) async {
    String cleanUrl = url.trim();
    if (cleanUrl.endsWith('/')) {
      cleanUrl = cleanUrl.substring(0, cleanUrl.length - 1);
    }
    _baseUrl = cleanUrl;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_defaultUrlKey, _baseUrl);
  }

  Map<String, String> _headers({bool withAuth = false}) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (withAuth && _token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  // --- AUTENTICAZIONE AZIENDA ---

  Future<Map<String, dynamic>> registerAzienda({
    required String nome,
    required String email,
    required String password,
  }) async {
    final url = Uri.parse('$_baseUrl/api/auth/register');
    final response = await http.post(
      url,
      headers: _headers(),
      body: jsonEncode({
        'nome': nome,
        'email': email,
        'password': password,
      }),
    );

    final data = jsonDecode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    } else {
      throw Exception(data['message'] ?? 'Errore durante la registrazione (${response.statusCode})');
    }
  }

  Future<Map<String, dynamic>> loginAzienda({
    required String email,
    required String password,
  }) async {
    final url = Uri.parse('$_baseUrl/api/auth/login');
    final response = await http.post(
      url,
      headers: _headers(),
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    final data = jsonDecode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      _token = data['token'];
      _currentAzienda = Azienda.fromJson(data['azienda']);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, _token!);
      await prefs.setString(_aziendaKey, jsonEncode(_currentAzienda!.toJson()));

      return data;
    } else {
      throw Exception(data['message'] ?? 'Credenziali non valide (${response.statusCode})');
    }
  }

  Future<void> logout() async {
    _token = null;
    _currentAzienda = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_aziendaKey);
  }

  // --- ANNUNCI (PUBBLICI & AZIENDA) ---

  Future<List<Annuncio>> getAnnunci() async {
    final url = Uri.parse('$_baseUrl/api/annunci');
    final response = await http.get(url, headers: _headers());

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((item) => Annuncio.fromJson(item)).toList();
    } else {
      throw Exception('Errore nel recupero degli annunci (${response.statusCode})');
    }
  }

  Future<Annuncio> getAnnuncioById(int id) async {
    final url = Uri.parse('$_baseUrl/api/annunci/$id');
    final response = await http.get(url, headers: _headers());

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return Annuncio.fromJson(data);
    } else {
      throw Exception('Errore nel recupero del dettaglio annuncio');
    }
  }

  Future<Annuncio> creaAnnuncio({
    required String titolo,
    required String descrizione,
    String? luogo,
    String? tipoContratto,
  }) async {
    if (!isLoggedIn) throw Exception('Autenticazione richiesta');

    final url = Uri.parse('$_baseUrl/api/annunci');
    final response = await http.post(
      url,
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'titolo': titolo,
        'descrizione': descrizione,
        'luogo': luogo ?? '',
        'tipoContratto': tipoContratto ?? '',
      }),
    );

    final data = jsonDecode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return Annuncio.fromJson(data['annuncio'] ?? data);
    } else {
      throw Exception(data['message'] ?? 'Errore durante la pubblicazione dell\'annuncio');
    }
  }

  Future<List<Annuncio>> getAnnunciAzienda() async {
    if (!isLoggedIn) throw Exception('Autenticazione richiesta');

    final url = Uri.parse('$_baseUrl/api/azienda/annunci');
    final response = await http.get(url, headers: _headers(withAuth: true));

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((item) => Annuncio.fromJson(item)).toList();
    } else {
      throw Exception('Errore nel recupero degli annunci aziendali');
    }
  }

  // --- CANDIDATURE ---

  Future<List<Candidatura>> getCandidaturePerAnnuncio(int annuncioId) async {
    if (!isLoggedIn) throw Exception('Autenticazione richiesta');

    final url = Uri.parse('$_baseUrl/api/annunci/$annuncioId/candidature');
    final response = await http.get(url, headers: _headers(withAuth: true));

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((item) => Candidatura.fromJson(item)).toList();
    } else {
      throw Exception('Errore nel recupero delle candidature');
    }
  }

  Future<bool> inviaCandidatura({
    required int annuncioId,
    required String nome,
    required String cognome,
    required String email,
    required String? filePath,
    required String fileName,
    Uint8List? fileBytes,
  }) async {
    if (isLoggedIn) {
      throw Exception('Le aziende autenticate non possono candidarsi agli annunci');
    }

    final url = Uri.parse('$_baseUrl/api/annunci/$annuncioId/candidature');
    final request = http.MultipartRequest('POST', url);

    request.fields['nome'] = nome;
    request.fields['cognome'] = cognome;
    request.fields['email'] = email;

    if (kIsWeb && fileBytes != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'curriculum',
          fileBytes,
          filename: fileName,
        ),
      );
    } else if (filePath != null && filePath.isNotEmpty) {
      request.files.add(
        await http.MultipartFile.fromPath(
          'curriculum',
          filePath,
          filename: fileName,
        ),
      );
    } else if (fileBytes != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'curriculum',
          fileBytes,
          filename: fileName,
        ),
      );
    } else {
      throw Exception('Nessun file curriculum selezionato');
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return true;
    } else {
      try {
        final data = jsonDecode(response.body);
        throw Exception(data['message'] ?? 'Errore nell\'invio della candidatura');
      } catch (e) {
        throw Exception('Errore nell\'invio della candidatura (${response.statusCode})');
      }
    }
  }

  // --- DOWNLOAD E APERTURA CURRICULUM ---

  String resolveFullUrl(String relativeOrAbsoluteUrl) {
    if (relativeOrAbsoluteUrl.startsWith('http://') || relativeOrAbsoluteUrl.startsWith('https://')) {
      return relativeOrAbsoluteUrl;
    }
    String path = relativeOrAbsoluteUrl.startsWith('/') ? relativeOrAbsoluteUrl : '/$relativeOrAbsoluteUrl';
    return '$_baseUrl$path';
  }

  Future<void> apriCurriculum({
    required String cvUrl,
    required String fileName,
  }) async {
    final fullUrl = resolveFullUrl(cvUrl);

    if (kIsWeb) {
      final uri = Uri.parse(fullUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        throw Exception('Impossibile aprire il file nel browser');
      }
      return;
    }

    try {
      // Download the file to local temporary storage
      final response = await http.get(
        Uri.parse(fullUrl),
        headers: _headers(withAuth: true),
      );

      if (response.statusCode == 200) {
        final tempDir = await getTemporaryDirectory();
        final sanitizedFileName = fileName.isEmpty ? 'curriculum.pdf' : fileName;
        final localFile = File('${tempDir.path}/$sanitizedFileName');
        await localFile.writeAsBytes(response.bodyBytes);

        final result = await OpenFilex.open(localFile.path);
        if (result.type != ResultType.done) {
          // If OpenFilex cannot open it, fallback to url_launcher
          final uri = Uri.parse(fullUrl);
          if (await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          } else {
            throw Exception('Impossibile visualizzare il file: ${result.message}');
          }
        }
      } else {
        throw Exception('Errore nel download del curriculum (${response.statusCode})');
      }
    } catch (e) {
      // Fallback: try launching the URL directly
      final uri = Uri.parse(fullUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        rethrow;
      }
    }
  }
}
