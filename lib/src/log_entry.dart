import 'log_level.dart';

/// Represents one log payload item sent to ingest.
class LogEntry {
  LogEntry({
    required this.level,
    required this.message,
    required this.service,
    DateTime? timestamp,
    Map<String, Object?>? metadata,
  }) : timestamp = (timestamp ?? DateTime.now().toUtc()).toIso8601String(),
       metadata = metadata == null ? null : Map.unmodifiable(metadata);

  final LogLevel level;
  final String message;
  final String service;
  final String timestamp;
  final Map<String, Object?>? metadata;

  Map<String, Object?> toJson({bool warnAsWarning = false}) {
    final effectiveMetadata = metadata ?? const <String, Object?>{};

    return <String, Object?>{
      'level': level.toWireValue(warnAsWarning: warnAsWarning),
      'message': message,
      'service': service,
      'timestamp': timestamp,
      'metadata': effectiveMetadata,
    };
  }
}
