import 'package:uuid/uuid.dart';
import 'usage_log.dart';

class ApiKey {
  final String id;
  String name;
  String service;
  String keyValue; // Encrypted before saving to JSON if needed, or entire vault is encrypted.
  String? folderId;
  String environment; // prod, staging, test
  String notes;
  List<String> tags;
  String color;
  DateTime created;
  DateTime lastUsed;
  DateTime? expires;
  String lastTestedStatus;
  String usageNotes;
  List<UsageLog> usageHistory;
  bool isFavorite;

  ApiKey({
    String? id,
    required this.name,
    required this.service,
    required this.keyValue,
    this.folderId,
    this.environment = 'prod',
    this.notes = '',
    this.tags = const [],
    this.color = '#000000',
    DateTime? created,
    DateTime? lastUsed,
    this.expires,
    this.lastTestedStatus = 'untested',
    this.usageNotes = '',
    this.usageHistory = const [],
    this.isFavorite = false,
  })  : id = id ?? const Uuid().v4(),
        created = created ?? DateTime.now(),
        lastUsed = lastUsed ?? DateTime.now();

  factory ApiKey.fromJson(Map<String, dynamic> json) {
    return ApiKey(
      id: json['id'],
      name: json['name'],
      service: json['service'],
      keyValue: json['keyValue'],
      folderId: json['folderId'],
      environment: json['environment'] ?? 'prod',
      notes: json['notes'] ?? '',
      tags: List<String>.from(json['tags'] ?? []),
      color: json['color'] ?? '#000000',
      created: DateTime.parse(json['created']),
      lastUsed: DateTime.parse(json['lastUsed']),
      expires: json['expires'] != null ? DateTime.parse(json['expires']) : null,
      lastTestedStatus: json['lastTestedStatus'] ?? 'untested',
      usageNotes: json['usageNotes'] ?? '',
      usageHistory: json['usageHistory'] != null 
          ? (json['usageHistory'] as List).map((e) => UsageLog.fromJson(e)).toList() 
          : [],
      isFavorite: json['isFavorite'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'service': service,
      'keyValue': keyValue,
      'folderId': folderId,
      'environment': environment,
      'notes': notes,
      'tags': tags,
      'color': color,
      'created': created.toIso8601String(),
      'lastUsed': lastUsed.toIso8601String(),
      'expires': expires?.toIso8601String(),
      'lastTestedStatus': lastTestedStatus,
      'usageNotes': usageNotes,
      'usageHistory': usageHistory.map((e) => e.toJson()).toList(),
      'isFavorite': isFavorite,
    };
  }

  bool get isExpired {
    if (expires == null) return false;
    return DateTime.now().isAfter(expires!);
  }

  bool get isExpiringSoon {
    if (expires == null || isExpired) return false;
    final diff = expires!.difference(DateTime.now());
    return diff.inDays <= 7;
  }

  int? get daysUntilExpiration {
    if (expires == null) return null;
    return expires!.difference(DateTime.now()).inDays;
  }

  String get expirationLabel {
    if (expires == null) return 'No expiry';
    if (isExpired) {
      final daysAgo = DateTime.now().difference(expires!).inDays;
      return daysAgo == 0 ? 'Expired today' : 'Expired $daysAgo day${daysAgo == 1 ? "" : "s"} ago';
    }
    final daysLeft = daysUntilExpiration ?? 0;
    if (daysLeft == 0) return 'Expires today';
    if (daysLeft == 1) return 'Expires tomorrow';
    if (daysLeft <= 7) return 'Expires in $daysLeft days';
    return 'Expires ${expires!.year}-${expires!.month.toString().padLeft(2, '0')}-${expires!.day.toString().padLeft(2, '0')}';
  }

  void addUsageLog(UsageLog log) {
    usageHistory = List.from(usageHistory)..insert(0, log);
    if (usageHistory.length > 50) {
      usageHistory = usageHistory.sublist(0, 50);
    }
  }
}
