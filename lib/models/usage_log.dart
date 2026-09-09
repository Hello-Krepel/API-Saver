class UsageLog {
  final DateTime timestamp;
  final String action; // 'copied', 'tested', 'edited', etc.
  final String? details;

  UsageLog({
    required this.timestamp,
    required this.action,
    this.details,
  });

  factory UsageLog.fromJson(Map<String, dynamic> json) {
    return UsageLog(
      timestamp: DateTime.parse(json['timestamp']),
      action: json['action'],
      details: json['details'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'timestamp': timestamp.toIso8601String(),
      'action': action,
      'details': details,
    };
  }
}
