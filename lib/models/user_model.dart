class AppUser {
  final String id;
  final String username;
  final String email;
  final String password;
  final String imageData; // ảnh dạng base64

  AppUser({
    required this.id,
    required this.username,
    required this.email,
    this.password = '******',
    this.imageData = '',
  });

  factory AppUser.fromMap(String id, Map<String, dynamic> data) => AppUser(
        id: id,
        username: data['username'] ?? '',
        email: data['email'] ?? '',
        imageData: data['imageData'] ?? '',
        password: data['password'] ?? '******',
      );

  Map<String, dynamic> toMap() => {
        'username': username,
        'email': email,
        'imageData': imageData,
        'password': password,
      };
}
