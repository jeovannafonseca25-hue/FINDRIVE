/// Authenticated driver returned by `POST /login` or `POST /register`.
class Session {
  const Session({
    required this.token,
    required this.userId,
    required this.email,
    required this.name,
  });

  factory Session.fromAuthJson(Map<String, dynamic> json) {
    final user = Map<String, dynamic>.from(json['user'] as Map);
    return Session(
      token: json['accessToken'] as String,
      userId: (user['id'] as num).toInt(),
      email: user['email'] as String,
      name: (user['name'] as String?) ?? '',
    );
  }

  factory Session.fromJson(Map<String, dynamic> json) => Session(
    token: json['token'] as String,
    userId: (json['userId'] as num).toInt(),
    email: json['email'] as String,
    name: json['name'] as String,
  );

  final String token;
  final int userId;
  final String email;
  final String name;

  Map<String, dynamic> toJson() => {
    'token': token,
    'userId': userId,
    'email': email,
    'name': name,
  };
}
