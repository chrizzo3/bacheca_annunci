import 'dart:convert';
import 'dart:io';

import 'package:bacheca_annunci_backend/server.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

void main() {
  late Directory tempDir;
  late BackendServer server;
  late String baseUrl;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('bacheca_backend_test_');
    server = await startBackendServer(
      host: '127.0.0.1',
      port: 0,
      dataDirPath: tempDir.path,
    );
    baseUrl = 'http://127.0.0.1:${server.port}';
  });

  tearDown(() async {
    await server.close(force: true);
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('Flusso completo S1, S2, S3 e persistenza su disco', () async {
    // Health check
    final healthRes = await http.get(Uri.parse('$baseUrl/api/health'));
    expect(healthRes.statusCode, 200);
    expect(jsonDecode(healthRes.body)['status'], 'ok');

    // S1 - Registrazione azienda (R1)
    final regRes = await http.post(
      Uri.parse('$baseUrl/api/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'nome': 'Acme Srl',
        'email': 'hr@acme.it',
        'password': 'password123',
      }),
    );
    expect(regRes.statusCode, 201);
    final regBody = jsonDecode(regRes.body) as Map<String, dynamic>;
    expect(regBody['azienda']['nome'], 'Acme Srl');
    expect(regBody['azienda']['email'], 'hr@acme.it');

    // Registrazione duplicata -> 409
    final dupRes = await http.post(
      Uri.parse('$baseUrl/api/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'nome': 'Acme Clone',
        'email': 'HR@acme.it',
        'password': 'password123',
      }),
    );
    expect(dupRes.statusCode, 409);

    // S1 - Login azienda (R2)
    final badLoginRes = await http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': 'hr@acme.it',
        'password': 'wrongpassword',
      }),
    );
    expect(badLoginRes.statusCode, 401);

    final loginRes = await http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': 'hr@acme.it',
        'password': 'password123',
      }),
    );
    expect(loginRes.statusCode, 200);
    final loginBody = jsonDecode(loginRes.body) as Map<String, dynamic>;
    final token = loginBody['token'] as String;
    expect(token, isNotEmpty);

    // Pubblicazione annuncio senza auth -> 401
    final unauthPost = await http.post(
      Uri.parse('$baseUrl/api/annunci'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'titolo': 'Non autorizzato',
        'descrizione': 'Non deve passare',
      }),
    );
    expect(unauthPost.statusCode, 401);

    // S1 - Pubblicazione annuncio autenticata (R4)
    final createRes = await http.post(
      Uri.parse('$baseUrl/api/annunci'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'titolo': 'Sviluppatore Flutter',
        'descrizione': 'Cerchiamo dev Flutter per app mobile iOS e Android.',
        'luogo': 'Milano',
        'tipoContratto': 'Full-time',
      }),
    );
    expect(createRes.statusCode, 201);
    final createBody = jsonDecode(createRes.body) as Map<String, dynamic>;
    final annuncio = createBody['annuncio'] as Map<String, dynamic>;
    final annuncioId = annuncio['id'] as int;
    expect(annuncio['titolo'], 'Sviluppatore Flutter');
    expect(annuncio['aziendaNome'], 'Acme Srl');

    // S2 - Consultazione bacheca pubblica senza autenticazione (R5)
    final listRes = await http.get(Uri.parse('$baseUrl/api/annunci'));
    expect(listRes.statusCode, 200);
    final listBody = jsonDecode(listRes.body) as List<dynamic>;
    expect(listBody.length, 1);
    expect(listBody.first['titolo'], 'Sviluppatore Flutter');

    final detailRes = await http.get(Uri.parse('$baseUrl/api/annunci/$annuncioId'));
    expect(detailRes.statusCode, 200);
    expect(jsonDecode(detailRes.body)['descrizione'], contains('dev Flutter'));

    // Azienda autenticata (sia proprietaria che altra) NON può candidarsi (403)
    final ownerApplyReq = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/api/annunci/$annuncioId/candidature'),
    )
      ..headers['Authorization'] = 'Bearer $token'
      ..fields['nome'] = 'Acme'
      ..fields['cognome'] = 'Srl'
      ..fields['email'] = 'hr@acme.it'
      ..files.add(
        http.MultipartFile.fromBytes(
          'curriculum',
          utf8.encode('%PDF-1.4\n%%EOF'),
          filename: 'cv.pdf',
        ),
      );
    final ownerApplyRes =
        await http.Response.fromStream(await ownerApplyReq.send());
    expect(ownerApplyRes.statusCode, 403);

    // S2 - Invio candidatura multipart con CV PDF (R6)
    final pdfBytes = utf8.encode('%PDF-1.4\n%Mock CV content\n%%EOF');
    final multipartReq = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/api/annunci/$annuncioId/candidature'),
    )
      ..fields['nome'] = 'Mario'
      ..fields['cognome'] = 'Rossi'
      ..fields['email'] = 'mario.rossi@example.com'
      ..files.add(
        http.MultipartFile.fromBytes(
          'curriculum',
          pdfBytes,
          filename: 'cv_mario_rossi.pdf',
        ),
      );

    final multipartStreamed = await multipartReq.send();
    final multipartRes = await http.Response.fromStream(multipartStreamed);
    expect(multipartRes.statusCode, 201);

    // S3 - Azienda visualizza propri annunci e candidature ricevute (R7)
    final myAnnunciRes = await http.get(
      Uri.parse('$baseUrl/api/azienda/annunci'),
      headers: {'Authorization': 'Bearer $token'},
    );
    expect(myAnnunciRes.statusCode, 200);
    final myAnnunci = jsonDecode(myAnnunciRes.body) as List<dynamic>;
    expect(myAnnunci.length, 1);
    expect(myAnnunci.first['candidatureCount'], 1);

    final candListRes = await http.get(
      Uri.parse('$baseUrl/api/annunci/$annuncioId/candidature'),
      headers: {'Authorization': 'Bearer $token'},
    );
    expect(candListRes.statusCode, 200);
    final candList = jsonDecode(candListRes.body) as List<dynamic>;
    expect(candList.length, 1);
    final cand = candList.first as Map<String, dynamic>;
    expect(cand['nome'], 'Mario');
    expect(cand['cognome'], 'Rossi');
    expect(cand['cvNomeFile'], 'cv_mario_rossi.pdf');
    final cvUrl = cand['cvUrl'] as String;

    // Altra azienda non può vedere le candidature di Acme Srl (403)
    await http.post(
      Uri.parse('$baseUrl/api/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'nome': 'Altra Spa',
        'email': 'info@altra.it',
        'password': 'password123',
      }),
    );
    final otherLoginRes = await http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': 'info@altra.it',
        'password': 'password123',
      }),
    );
    final otherToken = jsonDecode(otherLoginRes.body)['token'] as String;
    final forbiddenRes = await http.get(
      Uri.parse('$baseUrl/api/annunci/$annuncioId/candidature'),
      headers: {'Authorization': 'Bearer $otherToken'},
    );
    expect(forbiddenRes.statusCode, 403);

    // Apertura/download del CV (sia con token URL che con Bearer auth)
    final cvDownloadRes = await http.get(
      Uri.parse('$baseUrl$cvUrl'),
      headers: {'Authorization': 'Bearer $token'},
    );
    expect(cvDownloadRes.statusCode, 200);
    expect(cvDownloadRes.bodyBytes, pdfBytes);

    final cvId = cand['id'];
    final cvDirectBearerRes = await http.get(
      Uri.parse('$baseUrl/api/candidature/$cvId/cv'),
      headers: {'Authorization': 'Bearer $token'},
    );
    expect(cvDirectBearerRes.statusCode, 200);
    expect(cvDirectBearerRes.bodyBytes, pdfBytes);

    final cvUnauthRes = await http.get(
      Uri.parse('$baseUrl/api/candidature/$cvId/cv'),
    );
    expect(cvUnauthRes.statusCode, 401);

    // Verifica persistenza dopo riavvio del server
    await server.close(force: true);
    server = await startBackendServer(
      host: '127.0.0.1',
      port: 0,
      dataDirPath: tempDir.path,
    );
    baseUrl = 'http://127.0.0.1:${server.port}';

    // Il token precedente deve restare valido dopo il riavvio e i dati devono essere intatti
    final persistedAnnunciRes = await http.get(
      Uri.parse('$baseUrl/api/azienda/annunci'),
      headers: {'Authorization': 'Bearer $token'},
    );
    expect(persistedAnnunciRes.statusCode, 200);
    final persistedAnnunci = jsonDecode(persistedAnnunciRes.body) as List<dynamic>;
    expect(persistedAnnunci.length, 1);
    expect(persistedAnnunci.first['titolo'], 'Sviluppatore Flutter');
    expect(persistedAnnunci.first['candidatureCount'], 1);

    final persistedCvRes = await http.get(Uri.parse('$baseUrl$cvUrl'));
    expect(persistedCvRes.statusCode, 200);
    expect(persistedCvRes.bodyBytes, pdfBytes);
  });
}
