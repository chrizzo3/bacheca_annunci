class AziendaRecord {
  final int id;
  final String nome;
  final String email;
  final String passwordSalt;
  final String passwordHash;
  final DateTime createdAt;

  const AziendaRecord({
    required this.id,
    required this.nome,
    required this.email,
    required this.passwordSalt,
    required this.passwordHash,
    required this.createdAt,
  });

  Map<String, dynamic> toPublicJson() {
    return {
      'id': id,
      'nome': nome,
      'email': email,
    };
  }

  Map<String, dynamic> toStorageJson() {
    return {
      'id': id,
      'nome': nome,
      'email': email,
      'passwordSalt': passwordSalt,
      'passwordHash': passwordHash,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory AziendaRecord.fromStorageJson(Map<String, dynamic> json) {
    return AziendaRecord(
      id: json['id'] as int,
      nome: json['nome'] as String,
      email: json['email'] as String,
      passwordSalt: json['passwordSalt'] as String,
      passwordHash: json['passwordHash'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
