/// Usuário autenticado.
class User {
  const User({required this.id, required this.name, required this.email});

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
  );

  final String id;
  final String name;
  final String email;

  /// Primeiro nome, para saudações.
  String get firstName => name.split(' ').first;

  /// Iniciais para o avatar (ex.: "Maria Silva" → "MS").
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'))
      ..removeWhere((p) => p.isEmpty);
    if (parts.isEmpty) return '?';
    final last = parts.length > 1 ? parts.last[0] : '';
    return '${parts.first[0]}$last'.toUpperCase();
  }

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'email': email};

  @override
  bool operator ==(Object other) =>
      other is User &&
      other.id == id &&
      other.name == name &&
      other.email == email;

  @override
  int get hashCode => Object.hash(id, name, email);
}

/// Resultado do login: token de acesso + usuário.
class SessionData {
  const SessionData({required this.token, required this.user});

  factory SessionData.fromJson(Map<String, dynamic> json) => SessionData(
    token: json['token'] as String,
    user: User.fromJson(json['user'] as Map<String, dynamic>),
  );

  final String token;
  final User user;

  Map<String, dynamic> toJson() => {'token': token, 'user': user.toJson()};
}
