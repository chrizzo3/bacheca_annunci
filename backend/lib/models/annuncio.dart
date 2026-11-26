class AnnuncioRecord {
  final int id;
  final String titolo;
  final String descrizione;
  final String luogo;
  final String tipoContratto;
  final int aziendaId;
  final DateTime createdAt;

  const AnnuncioRecord({
    required this.id,
    required this.titolo,
    required this.descrizione,
    required this.luogo,
    required this.tipoContratto,
    required this.aziendaId,
    required this.createdAt,
  });

  Map<String, dynamic> toPublicJson({
    required String aziendaNome,
    required int candidatureCount,
  }) {
    return {
      'id': id,
      'titolo': titolo,
      'descrizione': descrizione,
      'luogo': luogo,
      'tipoContratto': tipoContratto,
      'aziendaId': aziendaId,
      'aziendaNome': aziendaNome,
      'createdAt': createdAt.toIso8601String(),
      'candidatureCount': candidatureCount,
    };
  }

  Map<String, dynamic> toStorageJson() {
    return {
      'id': id,
      'titolo': titolo,
      'descrizione': descrizione,
      'luogo': luogo,
      'tipoContratto': tipoContratto,
      'aziendaId': aziendaId,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory AnnuncioRecord.fromStorageJson(Map<String, dynamic> json) {
    return AnnuncioRecord(
      id: json['id'] as int,
      titolo: json['titolo'] as String,
      descrizione: json['descrizione'] as String,
      luogo: (json['luogo'] as String?) ?? '',
      tipoContratto: (json['tipoContratto'] as String?) ?? '',
      aziendaId: json['aziendaId'] as int,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
