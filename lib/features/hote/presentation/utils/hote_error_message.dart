String hoteFriendlyError(Object error, {String fallback = 'Action impossible'}) {
  final raw = error.toString().replaceFirst('Exception: ', '').trim();
  final lower = raw.toLowerCase();

  if (lower.contains('connection') ||
      lower.contains('socket') ||
      lower.contains('network') ||
      lower.contains('timeout') ||
      lower.contains('receive timeout') ||
      lower.contains('send timeout')) {
    return 'Connexion indisponible. Verifie internet puis reessaie.';
  }

  if (lower.contains('401') || lower.contains('unauthorized')) {
    return 'Session expiree. Reconnecte-toi pour continuer.';
  }

  if (lower.contains('403') || lower.contains('forbidden')) {
    return "Tu n'as pas l'autorisation d'effectuer cette action.";
  }

  if (lower.contains('404') || lower.contains('not found')) {
    return 'Element introuvable. Il a peut-etre ete supprime ou deplace.';
  }

  if (lower.contains('500') ||
      lower.contains('server') ||
      lower.contains('internal')) {
    return 'Service momentanement indisponible. Reessaie dans un instant.';
  }

  if (raw.isEmpty || raw.startsWith('DioException')) return fallback;
  if (raw.length > 140) return fallback;
  return raw;
}
