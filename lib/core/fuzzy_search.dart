import 'dart:math' as math;

import '../models/provider_profile.dart';
import '../models/service_category.dart';

/// Typo-tolerant search: Levenshtein edit distance + token/substring
/// matching, so "barbr", "plumbr", "electrition" or "clening" still
/// find Barber / Plumber / Electrician / Home Cleaning.
///
/// Scores are 0..1 (1 = exact). A candidate matches when its best
/// token score is >= [_minScore] (0.55) or the query is a substring
/// of it. Results are ranked best score first.

const double _minScore = 0.55;

String _norm(String input) {
  var s = input.toLowerCase().trim();
  // Drop a trailing plural "s" so "barbers" matches "barber".
  s = s.replaceAll(RegExp(r'[^a-z0-9 ]'), ' ');
  return s.replaceAll(RegExp(r'\s+'), ' ').trim();
}

int levenshtein(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  var cur = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    cur[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      cur[j] = math.min(
        math.min(cur[j - 1] + 1, prev[j] + 1),
        prev[j - 1] + cost,
      );
    }
    final tmp = prev;
    prev = cur;
    cur = tmp;
  }
  return prev[b.length];
}

double _similarity(String a, String b) {
  if (a.isEmpty || b.isEmpty) return 0;
  final maxLen = math.max(a.length, b.length);
  return 1 - levenshtein(a, b) / maxLen;
}

/// Best score of [query] against a single candidate string, checking
/// the whole string and each word in it.
double _bestScore(String query, String candidate) {
  final q = _norm(query);
  final c = _norm(candidate);
  if (q.isEmpty || c.isEmpty) return 0;
  if (c.contains(q)) return 1;
  if (q.contains(c) && c.length >= 3) return 0.9;
  var best = _similarity(q, c);
  for (final word in c.split(' ')) {
    if (word.isEmpty) continue;
    // Short queries need a closer match so "ac" does not match "car".
    final wordScore = _similarity(q, word);
    if (wordScore > best) best = wordScore;
    if (word.startsWith(q) && q.length >= 3) {
      best = math.max(best, 0.85);
    }
  }
  // Token-by-token: every query word matching some candidate word.
  final qTokens = q.split(' ');
  if (qTokens.length > 1) {
    final cTokens = c.split(' ');
    var total = 0.0;
    for (final qt in qTokens) {
      var tokenBest = 0.0;
      for (final ct in cTokens) {
        tokenBest = math.max(tokenBest, _similarity(qt, ct));
        if (ct.contains(qt)) tokenBest = math.max(tokenBest, 0.95);
      }
      total += tokenBest;
    }
    best = math.max(best, total / qTokens.length);
  }
  return best;
}

bool _matches(String query, String candidate) =>
    _bestScore(query, candidate) >= _minScore;

/// Ranked services for a (possibly misspelled) query.
/// Each entry is (service, score), best first.
List<({ServiceCategory service, double score})> searchServices(
  String query,
  List<ServiceCategory> services,
) {
  final scored = <({ServiceCategory service, double score})>[];
  for (final service in services) {
    final score = math.max(
      _bestScore(query, service.name),
      math.max(
        _bestScore(query, service.id),
        _bestScore(query, service.description),
      ),
    );
    if (score >= _minScore) {
      scored.add((service: service, score: score));
    }
  }
  scored.sort((a, b) => b.score.compareTo(a.score));
  return scored;
}

/// Ranked providers for a (possibly misspelled) query, matching the
/// provider name, area, service name/id and service description.
List<({ProviderProfile provider, double score})> searchProviders(
  String query,
  List<ProviderProfile> providers, {
  required String Function(String serviceId) serviceName,
}) {
  final scored = <({ProviderProfile provider, double score})>[];
  for (final provider in providers) {
    final score = [
      _bestScore(query, provider.name),
      _bestScore(query, provider.area),
      _bestScore(query, serviceName(provider.serviceId)),
      _bestScore(query, provider.serviceId),
      _bestScore(query, provider.description),
    ].reduce(math.max);
    if (_matches(query, provider.name) ||
        _matches(query, provider.area) ||
        score >= _minScore) {
      scored.add((provider: provider, score: score));
    }
  }
  scored.sort((a, b) => b.score.compareTo(a.score));
  return scored;
}
