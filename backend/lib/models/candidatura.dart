class CandidaturaRecord {
  final int id;
  final int annuncioId;
  final String nome;
  final String cognome;
  final String email;
  final String cvStoredFileName;
  final String cvNomeFile;
  final String cvMimeType;
  final String downloadToken;
  final DateTime createdAt;

  const CandidaturaRecord({
    required this.id,
    required this.annuncioId,
    required this.nome,
    required this.cognome,
    required this.email,
    required this.cvStoredFileName,
    required this.cvNomeFile,
    required this.cvMimeType,
    required this.downloadToken,
    required this.createdAt,
  });

  Map<String, dynamic> toPublicJson() {
    return {
      'id': id,
      'annuncioId': annuncioId,
      'nome': nome,
      'cognome': cognome,
      'email': email,
      'cvUrl': '/api/candidature/$id/cv?t=$downloadToken',
      'cvNomeFile': cvNomeFile,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toStorageJson() {
    return {
      'id': id,
      'annuncioId': annuncioId,
      'nome': nome,
      'cognome': cognome,
      'email': email,
      'cvStoredFileName': cvStoredFileName,
      'cvNomeFile': cvNomeFile,
      'cvMimeType': cvMimeType,
      'downloadToken': downloadToken,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory CandidaturaRecord.fromStorageJson(Map<String, dynamic> json) {
    return CandidaturaRecord(
      id: json['id'] as int,
      annuncioId: json['annuncioId'] as int,
      nome: json['nome'] as String,
      cognome: json['cognome'] as String,
      email: json['email'] as String,
      cvStoredFileName: json['cvStoredFileName'] as String,
      cvNomeFile: json['cvNomeFile'] as String,
      cvMimeType: (json['cvMimeType'] as String?) ?? 'application/pdf',
      downloadToken: json['downloadToken'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
