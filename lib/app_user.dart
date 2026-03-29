class AppUser {
  const AppUser({
    required this.id,
    required this.username,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.image,
    this.accessToken,
    this.refreshToken,
    this.isLocal = false,
  });

  final int id;
  final String username;
  final String firstName;
  final String lastName;
  final String email;
  final String? image;
  final String? accessToken;
  final String? refreshToken;
  final bool isLocal;

  String get fullName {
    final name = '$firstName $lastName'.trim();
    return name.isEmpty ? username : name;
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse('${json['id']}') ?? 0,
      username: json['username'] as String? ?? '',
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      image: json['image'] as String?,
      accessToken: json['accessToken'] as String? ?? json['token'] as String?,
      refreshToken: json['refreshToken'] as String?,
      isLocal: json['isLocal'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'image': image,
      'accessToken': accessToken,
      'refreshToken': refreshToken,
      'isLocal': isLocal,
    };
  }

  AppUser copyWith({
    int? id,
    String? username,
    String? firstName,
    String? lastName,
    String? email,
    String? image,
    String? accessToken,
    String? refreshToken,
    bool? isLocal,
  }) {
    return AppUser(
      id: id ?? this.id,
      username: username ?? this.username,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      image: image ?? this.image,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      isLocal: isLocal ?? this.isLocal,
    );
  }
}
