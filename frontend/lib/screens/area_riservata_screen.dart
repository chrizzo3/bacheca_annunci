import 'package:flutter/material.dart';
import '../models/annuncio.dart';
import '../services/api_service.dart';
import 'nuovo_annuncio_screen.dart';
import 'candidature_annuncio_screen.dart';

class AreaRiservataScreen extends StatefulWidget {
  const AreaRiservataScreen({super.key});

  @override
  State<AreaRiservataScreen> createState() => _AreaRiservataScreenState();
}

class _AreaRiservataScreenState extends State<AreaRiservataScreen> {
  final ApiService _api = ApiService();
  late Future<List<Annuncio>> _mieiAnnunciFuture;

  @override
  void initState() {
    super.initState();
    _loadMieiAnnunci();
  }

  void _loadMieiAnnunci() {
    setState(() {
      _mieiAnnunciFuture = _api.getAnnunciAzienda();
    });
  }

  Future<void> _logout() async {
    final confermato = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.logout, color: Colors.orangeAccent),
            SizedBox(width: 8),
            Text('Conferma Logout'),
          ],
        ),
        content: const Text('Sei sicuro di voler uscire dall\'area riservata?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Esci'),
          ),
        ],
      ),
    );

    if (confermato == true) {
      await _api.logout();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Disconnessione effettuata con successo'),
            backgroundColor: Colors.blueGrey,
          ),
        );
        Navigator.of(context).pop(true);
      }
    }
  }

  Future<void> _apriNuovoAnnuncio() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (context) => const NuovoAnnuncioScreen()),
    );
    if (result == true) {
      _loadMieiAnnunci();
    }
  }

  Widget _buildHeaderCard() {
    final azienda = _api.currentAzienda;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.teal.shade800,
            Colors.teal.shade900,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.business, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      azienda?.nome ?? 'Azienda Autenticata',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      azienda?.email ?? '',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white24),
          const SizedBox(height: 8),
          const Text(
            'Gestisci le offerte di lavoro della tua azienda e consulta le candidature ricevute con i relativi curriculum vitae.',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Area Riservata Azienda'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            onPressed: _logout,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _apriNuovoAnnuncio,
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Pubblica Annuncio'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => _loadMieiAnnunci(),
        child: FutureBuilder<List<Annuncio>>(
          future: _mieiAnnunciFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Column(
                children: [
                  _buildHeaderCard(),
                  const Expanded(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              );
            }

            if (snapshot.hasError) {
              return ListView(
                children: [
                  _buildHeaderCard(),
                  Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
                        const SizedBox(height: 12),
                        Text(
                          snapshot.error.toString().replaceAll('Exception: ', ''),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _loadMieiAnnunci,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Riprova'),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }

            final annunci = snapshot.data ?? [];

            return ListView.builder(
              padding: const EdgeInsets.only(bottom: 80),
              itemCount: annunci.length + 2, // header + title + items
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _buildHeaderCard();
                }

                if (index == 1) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'I tuoi annunci pubblicati',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh, size: 20),
                          onPressed: _loadMieiAnnunci,
                          tooltip: 'Ricarica',
                        ),
                      ],
                    ),
                  );
                }

                if (annunci.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.post_add, size: 64, color: Colors.white.withValues(alpha: 0.3)),
                          const SizedBox(height: 16),
                          const Text(
                            'Nessun annuncio pubblicato',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Pubblica il tuo primo annuncio cliccando il pulsante in basso.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white60),
                          ),
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            onPressed: _apriNuovoAnnuncio,
                            icon: const Icon(Icons.add),
                            label: const Text('Pubblica Annuncio'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final item = annunci[index - 2];

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => CandidatureAnnuncioScreen(annuncio: item),
                          ),
                        );
                        _loadMieiAnnunci();
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.titolo,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: item.candidatureCount > 0
                                        ? Colors.teal.withValues(alpha: 0.25)
                                        : Colors.grey.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: item.candidatureCount > 0
                                          ? Colors.tealAccent.withValues(alpha: 0.5)
                                          : Colors.grey.withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.people,
                                        size: 15,
                                        color: item.candidatureCount > 0
                                            ? Colors.tealAccent
                                            : Colors.white60,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        '${item.candidatureCount} ${item.candidatureCount == 1 ? "candidatura" : "candidature"}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: item.candidatureCount > 0
                                              ? Colors.tealAccent
                                              : Colors.white70,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.descrizione,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white70, fontSize: 13),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                if (item.luogo.isNotEmpty) ...[
                                  const Icon(Icons.location_on_outlined, size: 14, color: Colors.white54),
                                  const SizedBox(width: 4),
                                  Text(
                                    item.luogo,
                                    style: const TextStyle(fontSize: 12, color: Colors.white60),
                                  ),
                                  const SizedBox(width: 14),
                                ],
                                if (item.tipoContratto.isNotEmpty) ...[
                                  const Icon(Icons.work_outline, size: 14, color: Colors.white54),
                                  const SizedBox(width: 4),
                                  Text(
                                    item.tipoContratto,
                                    style: const TextStyle(fontSize: 12, color: Colors.white60),
                                  ),
                                ],
                                const Spacer(),
                                Text(
                                  'Vedi candidature',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.arrow_forward,
                                  size: 14,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
