import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bacheca_annunci/main.dart';
import 'package:bacheca_annunci/models/annuncio.dart';
import 'package:bacheca_annunci/screens/candidatura_screen.dart';
import 'package:bacheca_annunci/screens/dettaglio_annuncio_screen.dart';
import 'package:bacheca_annunci/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('App starts and displays title', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await ApiService().init();
    await tester.pumpWidget(const BachecaAnnunciApp());
    expect(find.text('Bacheca Lavoro'), findsOneWidget);
  });

  testWidgets('Utente non autenticato può candidarsi all\'annuncio', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await ApiService().init();
    await ApiService().logout();

    final annuncio = Annuncio(
      id: 1,
      titolo: 'Sviluppatore Flutter',
      descrizione: 'Descrizione test',
      aziendaId: 10,
      aziendaNome: 'Acme Srl',
    );

    await tester.pumpWidget(
      MaterialApp(home: DettaglioAnnuncioScreen(annuncio: annuncio)),
    );

    expect(find.text('Candidati a questa offerta'), findsOneWidget);
  });

  testWidgets('Azienda autenticata non può candidarsi agli annunci', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'auth_token': 'fake-jwt-token',
      'auth_azienda': jsonEncode({
        'id': 1,
        'nome': 'Azienda Test',
        'email': 'azienda@test.it',
      }),
    });
    await ApiService().init();

    final annuncioAltraAzienda = Annuncio(
      id: 1,
      titolo: 'Sviluppatore Flutter',
      descrizione: 'Descrizione test',
      aziendaId: 2,
      aziendaNome: 'Altra Azienda',
    );

    await tester.pumpWidget(
      MaterialApp(home: DettaglioAnnuncioScreen(annuncio: annuncioAltraAzienda)),
    );

    expect(find.text('Candidati a questa offerta'), findsNothing);
    expect(
      find.text('Sei connesso come azienda: le aziende non possono candidarsi agli annunci.'),
      findsOneWidget,
    );

    final annuncioProprio = Annuncio(
      id: 2,
      titolo: 'Backend Dart',
      descrizione: 'Descrizione test',
      aziendaId: 1,
      aziendaNome: 'Azienda Test',
      candidatureCount: 3,
    );

    await tester.pumpWidget(
      MaterialApp(home: DettaglioAnnuncioScreen(annuncio: annuncioProprio)),
    );

    expect(find.text('Candidati a questa offerta'), findsNothing);
    expect(find.text('Vedi Candidature Ricevute (3)'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(home: CandidaturaScreen(annuncio: annuncioAltraAzienda)),
    );

    expect(find.text('Azione non consentita'), findsOneWidget);
    expect(find.text('Invia Candidatura'), findsOneWidget); // AppBar title only
  });
}
