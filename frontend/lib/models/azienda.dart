class Azienda {
  final int id;
  final String nome;
  final String email;

  Azienda({
    required this.id,
    required this.nome,
    required this.email,
  });

  factory Azienda.fromJson(Map<String, dynamic> json) {
    return Azienda(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      nome: json['nome'] ?? '',
      email: json['email'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nome': nome,
      'email': email,
    };
  }
}
