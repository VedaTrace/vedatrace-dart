import '../log_entry.dart';

/// In-memory queue for log entries while batching is enabled.
class LogBuffer {
  final List<LogEntry> _entries = <LogEntry>[];

  int get size => _entries.length;

  void enqueue(LogEntry entry) {
    _entries.add(entry);
  }

  List<LogEntry> drainUpTo(int batchSize) {
    if (_entries.isEmpty) {
      return <LogEntry>[];
    }

    final effectiveSize = batchSize <= 0 ? 1 : batchSize;
    final takeCount = _entries.length < effectiveSize
        ? _entries.length
        : effectiveSize;

    final drained = List<LogEntry>.unmodifiable(_entries.take(takeCount));
    _entries.removeRange(0, takeCount);
    return drained;
  }

  List<LogEntry> drainAll() {
    if (_entries.isEmpty) {
      return <LogEntry>[];
    }

    final drained = List<LogEntry>.unmodifiable(_entries);
    _entries.clear();
    return drained;
  }

  void clear() {
    _entries.clear();
  }
}
