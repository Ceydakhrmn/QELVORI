class AppUser {
  const AppUser({required this.id, required this.email, required this.name, this.isGuest = false});

  /// Someone trying the app without an account; their notes stay on the device.
  const AppUser.guest() : id = 'guest', email = '', name = 'Guest', isGuest = true;

  final String id;
  final String email;
  final String name;
  final bool isGuest;

  factory AppUser.fromJson(Map<String, dynamic> json) =>
      AppUser(id: json['id'] as String, email: json['email'] as String, name: json['name'] as String);
}
