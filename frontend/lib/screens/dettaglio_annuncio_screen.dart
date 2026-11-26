import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/annuncio.dart';
import '../services/api_service.dart';
import 'candidatura_screen.dart';
import 'candidature_annuncio_screen.dart';

class DettaglioAnnuncioScreen extends StatefulWidget {
  final Annuncio annuncio;

  const DettaglioAnnuncioScreen({
    super.key,
    required this.annuncio,
  });

  @override
  State<DettaglioAnnuncioScreen> createState() => _DettaglioAnnuncioScreenState();
}

class _DettaglioAnnuncioScreenState extends State<DettaglioAnnuncioScreen> {
  final ApiService _api = ApiService();

  @override
  Widget build(BuildContext context) {
    final a = widget.annuncio;
    final isLoggedIn = _api.isLoggedIn;
    final isOwner = isLoggedIn &&
        _api.currentAzienda != null &&
        a.aziendaId != null &&
        _api.currentAzienda!.id == a.aziendaId;

    final dateStr = a.createdAt != null
        ? DateFormat('dd/MM/yyyy').format(a.createdAt!.toLocal())
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dettaglio Offerta'),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 10,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isOwner)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.tealAccent),
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => CandidatureAnnuncioScreen(annuncio: a),
                        ),
                      );
                    },
                    icon: const Icon(Icons.people, color: Colors.tealAccent),
                    label: Text(
                      'Vedi Candidature Ricevute (${a.candidatureCount})',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                )
              else if (isLoggedIn)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, size: 20, color: Colors.tealAccent),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Sei connesso come azienda: le aziende non possono candidarsi agli annunci.',
                          style: TextStyle(fontSize: 13, color: Colors.white70),
                        ),
                      ),
                    ],
                  ),
                )
              else
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.teal,
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => CandidaturaScreen(annuncio: a),
                        ),
                      );
                    },
                    icon: const Icon(Icons.send),
                    label: const Text(
                      'Candidati a questa offerta',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.business,
                    size: 32,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.titolo,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        a.aziendaNome ?? 'Azienda Riservata',
                        style: TextStyle(
                          fontSize: 15,
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (a.luogo.isNotEmpty)
                  Chip(
                    avatar: const Icon(Icons.location_on_outlined, size: 16),
                    label: Text(a.luogo),
                  ),
                if (a.tipoContratto.isNotEmpty)
                  Chip(
                    avatar: const Icon(Icons.work_outline, size: 16),
                    label: Text(a.tipoContratto),
                  ),
                if (dateStr != null)
                  Chip(
                    avatar: const Icon(Icons.calendar_today_outlined, size: 14),
                    label: Text('Pubblicato il $dateStr'),
                  ),
              ],
            ),
            const SizedBox(height: 24),

            const Divider(),
            const SizedBox(height: 16),

            const Text(
              'Descrizione dell\'offerta di lavoro',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10),
              ),
              child: SelectableText(
                a.descrizione,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.6,
                  color: Colors.white70,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
