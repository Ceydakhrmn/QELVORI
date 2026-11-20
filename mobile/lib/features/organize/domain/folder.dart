class Folder {
  const Folder({required this.id, required this.name, this.color});

  final String id;
  final String name;

  /// A hex value like `#C2410C`, or `null` for the default color.
  final String? color;

  factory Folder.fromJson(Map<String, dynamic> json) =>
      Folder(id: json['id'] as String, name: json['name'] as String, color: json['color'] as String?);

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'color': color};
}

/// The longest names the server accepts.
const folderNameMaxLength = 100;
const tagNameMaxLength = 50;
