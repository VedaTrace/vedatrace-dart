import '../log_entry.dart';

/// Internal sink abstraction for decoupling logger API from transports.
abstract class LogSink {
  void add(LogEntry entry);
  void clear();
  int get length;
  List<LogEntry> snapshot();
}

/// In-memory sink used until real transports are added.
class InMemoryLogSink implements LogSink {
  final List<LogEntry> _entries = <LogEntry>[];

  @override
  void add(LogEntry entry) {
    _entries.add(entry);
  }

  @override
  void clear() {
    _entries.clear();
  }

  @override
  int get length => _entries.length;

  @override
  List<LogEntry> snapshot() => List<LogEntry>.unmodifiable(_entries);
}
