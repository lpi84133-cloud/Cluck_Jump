import 'dart:convert';

import '../deal/reply_ticket.dart';
import '../roost/coop_facade.dart';
import 'session_bag.dart';
import 'ua_maker.dart';

// ============================================================
// COOP GATE — posts the attribution body, reads the verdict
// ============================================================
// Sends the merged body to the gate endpoint. On an allowed reply the
// content link + ttl are cached so returning launches can fall back to
// them if the network later fails. A missing endpoint or any error
// yields a failure reply, which routes the user to the native game.
// ============================================================

class CoopGate {
  CoopGate(this._bag);

  final SessionBag _bag;

  Future<ReplyTicket> ask(Map<String, dynamic> body) async {
    final String endpoint = CoopFacade.gateEndpoint;
    if (endpoint.isEmpty) {
      return ReplyTicket.failure('no-endpoint');
    }

    try {
      final dynamic res = await coopWire
          .post(
            Uri.parse(endpoint),
            headers: <String, String>{'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode != 200) {
        return ReplyTicket.failure('http-${res.statusCode}');
      }

      final Map<String, dynamic> map =
          jsonDecode(res.body) as Map<String, dynamic>;
      final ReplyTicket ticket = ReplyTicket.fromMap(map);

      if (ticket.allowed && ticket.hasLink) {
        await _bag.writeCachedLink(ticket.link!);
        if (ticket.ttl != null) {
          await _bag.writeLinkTtl(ticket.ttl!);
        }
      }
      return ticket;
    } catch (e) {
      return ReplyTicket.failure(e.toString());
    }
  }

  Future<String?> cachedLink() => _bag.readCachedLink();
}
