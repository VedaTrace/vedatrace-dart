import '../log_entry.dart';

/// A transport receives log entries and delivers them to a destination.
abstract class VedaTraceTransport {
  Future<void> send(List<LogEntry> logs);

  Future<void> flush() async {}

  void dispose() {}
}
