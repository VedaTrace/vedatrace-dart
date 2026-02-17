import 'dart:convert';

import '../log_entry.dart';
import '../log_level.dart';
import '../safe_run.dart';
import '../vedatrace_config.dart';
import 'vedatrace_transport.dart';

/// Prints log entries to stdout in development environments.
class VedaTraceConsoleTransport extends VedaTraceTransport {
  VedaTraceConsoleTransport({this.enabled = true, this.onError});

  final bool enabled;
  final VedatraceOnError? onError;

  @override
  Future<void> send(List<LogEntry> logs) async {
    if (!enabled) {
      return;
    }

    safeRun<void>(() {
      for (final entry in logs) {
        final metadataSegment = _formatMetadata(entry.metadata);
        final line =
            '[${entry.timestamp}] '
            '[${entry.level.toWireValue()}] '
            '[${entry.service}] '
            '${entry.message}'
            '$metadataSegment';
        print(line);
      }
    }, onError: onError);
  }

  String _formatMetadata(Map<String, Object?>? metadata) {
    if (metadata == null || metadata.isEmpty) {
      return '';
    }

    final encoded = safeRun<String>(
      () => jsonEncode(metadata),
      onError: onError,
    );

    if (encoded == null) {
      return ' metadata=<invalid>';
    }

    return ' metadata=$encoded';
  }
}
