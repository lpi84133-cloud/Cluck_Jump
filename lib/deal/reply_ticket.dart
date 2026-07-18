/// Parsed reply from the gate endpoint.
///
/// Wire format is `{ ok, url, expires, message }`; the field names are
/// renamed here for readability but the raw JSON keys are mapped verbatim
/// so the backend contract stays intact.
class ReplyTicket {
  const ReplyTicket({
    required this.allowed,
    this.link,
    this.note,
    this.ttl,
  });

  /// Backend `ok` — true means show the WebView with [link].
  final bool allowed;

  /// Backend `url` — content URL to display.
  final String? link;

  /// Backend `message` — diagnostic note (e.g. "organic").
  final String? note;

  /// Backend `expires` — unix seconds after which the cached [link] should
  /// be refreshed.
  final int? ttl;

  factory ReplyTicket.fromMap(Map<String, dynamic> map) {
    return ReplyTicket(
      allowed: map['ok'] as bool? ?? false,
      link: map['url'] as String?,
      note: map['message'] as String?,
      ttl: map['expires'] as int?,
    );
  }

  factory ReplyTicket.failure(String note) =>
      ReplyTicket(allowed: false, note: note);

  bool get hasLink => link != null && link!.isNotEmpty;
}
