/// Supported log levels for VedaTrace events.
enum LogLevel { debug, info, warn, error, fatal }

extension LogLevelWireFormat on LogLevel {
  /// Returns the wire-level value expected by the ingest API.
  ///
  /// Set [warnAsWarning] to `true` for backend compatibility when
  /// `warning` is required instead of `warn`.
  String toWireValue({bool warnAsWarning = false}) {
    if (this == LogLevel.warn && warnAsWarning) {
      return 'warning';
    }

    return name;
  }
}
