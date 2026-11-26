import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/candidatura.dart';
import '../services/api_service.dart';

class DettaglioCandidaturaScreen extends StatefulWidget {
  final Candidatura candidatura;
  final String annuncioTitolo;

  const DettaglioCandidaturaScreen({
    super.key,
    required this.candidatura,
    required this.annuncioTitolo,
  });

  @override
  State<DettaglioCandidaturaScreen> createState() => _DettaglioCandidaturaScreenState();
}

class _DettaglioCandidaturaScreenState extends State<DettaglioCandidaturaScreen> {
  bool _isOpeningCv = false;

  Future<void> _apriCv() async {
    setState(() => _isOpeningCv = true);
    try {
      await ApiService().apriCurriculum(
        cvUrl: widget.candidatura.cvUrl,
        fileName: widget.candidatura.cvNomeFile,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Impossibile aprire il file: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isOpeningCv = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cand = widget.candidatura;
    final dateStr = cand.createdAt != null
        ? DateFormat('dd/MM/yyyy HH:mm').format(cand.createdAt!.toLocal())
        : 'Data non disponibile';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dettaglio Candidatura'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 38,
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: Text(
                        '${cand.nome.isNotEmpty ? cand.nome[0].toUpperCase() : ""}${cand.cognome.isNotEmpty ? cand.cognome[0].toUpperCase() : ""}',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '${cand.nome} ${cand.cognome}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.email_outlined, size: 16, color: Colors.tealAccent),
                        const SizedBox(width: 6),
                        SelectableText(
                          cand.email,
                          style: const TextStyle(
                            fontSize: 15,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            Card(
              elevation: 0,
              color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.work_outline, size: 18, color: Colors.tealAccent),
                        SizedBox(width: 8),
                        Text(
                          'Candidatura per l\'annuncio:',
                          style: TextStyle(fontSize: 12, color: Colors.white60),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.annuncioTitolo,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    const Divider(height: 20),
                    Row(
                      children: [
                        const Icon(Icons.access_time, size: 16, color: Colors.white60),
                        const SizedBox(width: 6),
                        Text(
                          'Data ricezione: $dateStr',
                          style: const TextStyle(fontSize: 13, color: Colors.white60),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              'Curriculum Vitae allegato',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.tealAccent.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.picture_as_pdf,
                          color: Colors.redAccent,
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cand.cvNomeFile,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Documento Curriculum',
                              style: TextStyle(color: Colors.white54, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.teal,
                      ),
                      onPressed: _isOpeningCv ? null : _apriCv,
                      icon: _isOpeningCv
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.file_open),
                      label: Text(
                        _isOpeningCv ? 'Apertura in corso...' : 'Apri Curriculum',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
