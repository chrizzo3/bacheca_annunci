import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/annuncio.dart';
import '../services/api_service.dart';
import 'dettaglio_annuncio_screen.dart';
import 'login_screen.dart';
import 'area_riservata_screen.dart';
import 'nuovo_annuncio_screen.dart';
import '../widgets/server_settings_dialog.dart';

class ElencoAnnunciScreen extends StatefulWidget {
  const ElencoAnnunciScreen({super.key});

  @override
  State<ElencoAnnunciScreen> createState() => _ElencoAnnunciScreenState();
}

class _ElencoAnnunciScreenState extends State<ElencoAnnunciScreen> {
  final ApiService _api = ApiService();
  late Future<List<Annuncio>> _annunciFuture;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _annunciFuture = _api.getAnnunci();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _ricaricaAnnunci() {
    setState(() {
      _annunciFuture = _api.getAnnunci();
    });
  }

  Future<void> _vaiAdAreaAzienda() async {
    if (_api.isLoggedIn) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => const AreaRiservataScreen()),
      );
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
    setState(() {
      _annunciFuture = _api.getAnnunci();
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isLoggedIn = _api.isLoggedIn;
    final azienda = _api.currentAzienda;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            SizedBox(width: 8),
            Text('Bacheca Lavoro'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Configura Server IP',
            icon: const Icon(Icons.dns_outlined),
            onPressed: () {
              ServerSettingsDialog.show(context, onSaved: _ricaricaAnnunci);
            },
          ),
          if (isLoggedIn)
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: Colors.tealAccent,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              onPressed: _vaiAdAreaAzienda,
              icon: const Icon(Icons.business_center, size: 18),
              label: Text(
                azienda?.nome ?? 'Area Azienda',
                overflow: TextOverflow.ellipsis,
              ),
            )
          else
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: _vaiAdAreaAzienda,
              icon: const Icon(Icons.login, size: 18),
              label: const Text('Area Azienda'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: isLoggedIn
          ? FloatingActionButton.extended(
              onPressed: () async {
                final created = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (context) => const NuovoAnnuncioScreen()),
                );
                if (created == true) {
                  _ricaricaAnnunci();
                }
              },
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Pubblica Annuncio'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cerca annunci per titolo, azienda o luogo...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
              ),
              onChanged: (val) {
                setState(() => _searchQuery = val.trim().toLowerCase());
              },
            ),
          ),

          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => _ricaricaAnnunci(),
              child: FutureBuilder<List<Annuncio>>(
                future: _annunciFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.cloud_off, size: 56, color: Colors.orangeAccent),
                            const SizedBox(height: 12),
                            const Text(
                              'Impossibile contattare il server',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Server attuale: ${_api.baseUrl}',
                              style: const TextStyle(fontSize: 12, color: Colors.tealAccent),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              snapshot.error.toString().replaceAll('Exception: ', ''),
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white70, fontSize: 13),
                            ),
                            const SizedBox(height: 20),
                            Wrap(
                              spacing: 12,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () {
                                    ServerSettingsDialog.show(context, onSaved: _ricaricaAnnunci);
                                  },
                                  icon: const Icon(Icons.settings),
                                  label: const Text('Modifica IP Server'),
                                ),
                                FilledButton.icon(
                                  onPressed: _ricaricaAnnunci,
                                  icon: const Icon(Icons.refresh),
                                  label: const Text('Riprova'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final allAnnunci = snapshot.data ?? [];
                  final annunci = _searchQuery.isEmpty
                      ? allAnnunci
                      : allAnnunci.where((a) {
                          return a.titolo.toLowerCase().contains(_searchQuery) ||
                              (a.aziendaNome?.toLowerCase().contains(_searchQuery) ?? false) ||
                              a.luogo.toLowerCase().contains(_searchQuery) ||
                              a.descrizione.toLowerCase().contains(_searchQuery);
                        }).toList();

                  if (annunci.isEmpty) {
                    return Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(32.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off, size: 64, color: Colors.white.withValues(alpha: 0.3)),
                            const SizedBox(height: 16),
                            Text(
                              _searchQuery.isNotEmpty
                                  ? 'Nessun annuncio trovato per "$_searchQuery"'
                                  : 'Bacheca vuota',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _searchQuery.isNotEmpty
                                  ? 'Prova a modificare i termini di ricerca.'
                                  : 'Non ci sono offerte di lavoro attive al momento.',
                              style: const TextStyle(color: Colors.white60),
                              textAlign: TextAlign.center,
                            ),
                            if (!isLoggedIn) ...[
                              const SizedBox(height: 24),
                              FilledButton.tonalIcon(
                                onPressed: _vaiAdAreaAzienda,
                                icon: const Icon(Icons.add_business),
                                label: const Text('Sei un\'azienda? Pubblica la prima offerta'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                    itemCount: annunci.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = annunci[index];
                      final dateStr = item.createdAt != null
                          ? DateFormat('dd/MM/yyyy').format(item.createdAt!.toLocal())
                          : null;

                      return Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => DettaglioAnnuncioScreen(annuncio: item),
                              ),
                            );
                            _ricaricaAnnunci();
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).colorScheme.primaryContainer,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        Icons.business,
                                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.titolo,
                                            style: const TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            item.aziendaNome ?? 'Azienda Riservata',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: Theme.of(context).colorScheme.primary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.arrow_forward_ios,
                                      size: 16,
                                      color: Colors.white38,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  item.descrizione,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.white70,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    if (item.luogo.isNotEmpty) ...[
                                      const Icon(
                                        Icons.location_on_outlined,
                                        size: 14,
                                        color: Colors.white54,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        item.luogo,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.white60,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                    ],
                                    if (item.tipoContratto.isNotEmpty) ...[
                                      const Icon(
                                        Icons.work_outline,
                                        size: 14,
                                        color: Colors.white54,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        item.tipoContratto,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.white60,
                                        ),
                                      ),
                                    ],
                                    const Spacer(),
                                    if (dateStr != null)
                                      Text(
                                        dateStr,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.white38,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
