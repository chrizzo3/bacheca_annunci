class Annuncio {
  final int id;
  final String titolo;
  final String descrizione;
  final String luogo;
  final String tipoContratto;
  final int? aziendaId;
  final String? aziendaNome;
  final DateTime? createdAt;
  final int candidatureCount;

  Annuncio({
    required this.id,
    required this.titolo,
    required this.descrizione,
    this.luogo = '',
    this.tipoContratto = '',
    this.aziendaId,
    this.aziendaNome,
    this.createdAt,
    this.candidatureCount = 0,
  });

  factory Annuncio.fromJson(Map<String, dynamic> json) {
    return Annuncio(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      titolo: json['titolo'] ?? '',
      descrizione: json['descrizione'] ?? '',
      luogo: json['luogo'] ?? '',
      tipoContratto: json['tipoContratto'] ?? json['tipo_contratto'] ?? '',
      aziendaId: json['aziendaId'] != null
          ? (json['aziendaId'] is int
              ? json['aziendaId']
              : int.tryParse(json['aziendaId'].toString()))
          : (json['azienda_id'] != null
              ? (json['azienda_id'] is int
                  ? json['azienda_id']
                  : int.tryParse(json['azienda_id'].toString()))
              : null),
      aziendaNome: json['aziendaNome'] ?? json['azienda_nome'] ?? json['azienda']?['nome'],
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : (json['created_at'] != null
              ? DateTime.tryParse(json['created_at'].toString())
              : null),
      candidatureCount: json['candidatureCount'] ?? json['candidature_count'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'titolo': titolo,
      'descrizione': descrizione,
      'luogo': luogo,
      'tipoContratto': tipoContratto,
      'aziendaId': aziendaId,
      'aziendaNome': aziendaNome,
      'createdAt': createdAt?.toIso8601String(),
      'candidatureCount': candidatureCount,
    };
  }
}
