import 'package:flutter/material.dart';
import '../services/api_service.dart';

class NuovoAnnuncioScreen extends StatefulWidget {
  const NuovoAnnuncioScreen({super.key});

  @override
  State<NuovoAnnuncioScreen> createState() => _NuovoAnnuncioScreenState();
}

class _NuovoAnnuncioScreenState extends State<NuovoAnnuncioScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titoloController = TextEditingController();
  final _descrizioneController = TextEditingController();
  final _luogoController = TextEditingController();
  String _tipoContratto = 'Full-time';
  bool _isLoading = false;

  final List<String> _tipiContratto = [
    'Full-time',
    'Part-time',
    'Tempo Indeterminato',
    'Tempo Determinato',
    'Stage / Tirocinio',
    'Freelance / P.IVA',
    'Da Remoto',
  ];

  @override
  void dispose() {
    _titoloController.dispose();
    _descrizioneController.dispose();
    _luogoController.dispose();
    super.dispose();
  }

  Future<void> _pubblicaAnnuncio() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final annuncio = await ApiService().creaAnnuncio(
        titolo: _titoloController.text.trim(),
        descrizione: _descrizioneController.text.trim(),
        luogo: _luogoController.text.trim(),
        tipoContratto: _tipoContratto,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Annuncio "${annuncio.titolo}" pubblicato con successo!'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nuovo Annuncio'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                elevation: 0,
                color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Icon(Icons.campaign, color: Theme.of(context).colorScheme.primary, size: 36),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Compila i dettagli dell\'offerta di lavoro da pubblicare sulla bacheca.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _titoloController,
                decoration: const InputDecoration(
                  labelText: 'Titolo dell\'annuncio *',
                  hintText: 'Es: Sviluppatore Flutter, Data Analyst...',
                  prefixIcon: Icon(Icons.title),
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Inserisci un titolo per l\'offerta di lavoro';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _luogoController,
                decoration: const InputDecoration(
                  labelText: 'Luogo / Sede',
                  hintText: 'Es: Milano (Ibrido), Roma, Remoto...',
                  prefixIcon: Icon(Icons.location_on_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _tipoContratto,
                decoration: const InputDecoration(
                  labelText: 'Tipo di Contratto',
                  prefixIcon: Icon(Icons.work_outline),
                  border: OutlineInputBorder(),
                ),
                items: _tipiContratto.map((tipo) {
                  return DropdownMenuItem(value: tipo, child: Text(tipo));
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _tipoContratto = val);
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descrizioneController,
                decoration: const InputDecoration(
                  labelText: 'Descrizione dell\'offerta *',
                  hintText: 'Mansioni, requisiti richiesti, benefit offerti...',
                  alignLabelWithHint: true,
                  prefixIcon: Padding(
                    padding: EdgeInsets.only(bottom: 90),
                    child: Icon(Icons.description_outlined),
                  ),
                  border: OutlineInputBorder(),
                ),
                maxLines: 6,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Inserisci la descrizione dell\'annuncio';
                  }
                  if (val.trim().length < 10) {
                    return 'La descrizione deve contenere almeno 10 caratteri';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: _isLoading ? null : _pubblicaAnnuncio,
                  icon: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.check_circle_outline),
                  label: Text(
                    _isLoading ? 'Pubblicazione in corso...' : 'Pubblica Annuncio',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
