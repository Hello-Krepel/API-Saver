import 'package:uuid/uuid.dart';
import 'api_key.dart';

class VaultFolder {
  final String id;
  String name;
  String color;
  
  VaultFolder({
    String? id,
    required this.name,
    this.color = '#000000',
  }) : id = id ?? const Uuid().v4();

  factory VaultFolder.fromJson(Map<String, dynamic> json) {
    return VaultFolder(
      id: json['id'],
      name: json['name'],
      color: json['color'] ?? '#000000',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'color': color,
    };
  }
}

class Vault {
  List<VaultFolder> folders;
  List<ApiKey> keys;
  // Note: the master password is never stored in the vault data model, only used for encryption.

  Vault({
    List<VaultFolder>? folders,
    List<ApiKey>? keys,
  })  : folders = folders ?? [],
        keys = keys ?? [];

  factory Vault.fromJson(Map<String, dynamic> json) {
    return Vault(
      folders: (json['folders'] as List?)
              ?.map((e) => VaultFolder.fromJson(e))
              .toList() ??
          [],
      keys: (json['keys'] as List?)
              ?.map((e) => ApiKey.fromJson(e))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'folders': folders.map((e) => e.toJson()).toList(),
      'keys': keys.map((e) => e.toJson()).toList(),
    };
  }
}
