class Candidatura {
  final int id;
  final int annuncioId;
  final String nome;
  final String cognome;
  final String email;
  final String cvUrl;
  final String cvNomeFile;
  final DateTime? createdAt;

  Candidatura({
    required this.id,
    required this.annuncioId,
    required this.nome,
    required this.cognome,
    required this.email,
    required this.cvUrl,
    required this.cvNomeFile,
    this.createdAt,
  });

  factory Candidatura.fromJson(Map<String, dynamic> json) {
    return Candidatura(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      annuncioId: json['annuncioId'] != null
          ? (json['annuncioId'] is int
              ? json['annuncioId']
              : int.parse(json['annuncioId'].toString()))
          : (json['annuncio_id'] is int
              ? json['annuncio_id']
              : int.parse(json['annuncio_id'].toString())),
      nome: json['nome'] ?? '',
      cognome: json['cognome'] ?? '',
      email: json['email'] ?? '',
      cvUrl: json['cvUrl'] ?? json['cv_url'] ?? '',
      cvNomeFile: json['cvNomeFile'] ?? json['cv_nome_file'] ?? json['cvOriginalName'] ?? 'curriculum.pdf',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : (json['created_at'] != null
              ? DateTime.tryParse(json['created_at'].toString())
              : null),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'annuncioId': annuncioId,
      'nome': nome,
      'cognome': cognome,
      'email': email,
      'cvUrl': cvUrl,
      'cvNomeFile': cvNomeFile,
      'createdAt': createdAt?.toIso8601String(),
    };
  }
}
