import 'package:dio/dio.dart';

String hoteFriendlyError(Object error,
    {String fallback = 'Action impossible'}) {
  if (error is DioException) {
    final status = error.response?.statusCode;
    final serverMessage = _serverMessage(error.response?.data);

    if (status == 401) {
      return 'Session expiree. Reconnecte-toi pour continuer.';
    }
    if (status == 403) {
      return "Tu n'as pas l'autorisation d'effectuer cette action.";
    }
    if (status == 404) {
      return serverMessage ??
          'Element introuvable. Il a peut-etre ete supprime ou deplace.';
    }
    if (status == 409 && serverMessage != null) return serverMessage;
    if (status == 400 && serverMessage != null) return serverMessage;
    if (status == 413) {
      return 'Les photos selectionnees sont trop volumineuses.';
    }
    if (status != null && status >= 500) {
      return 'Service momentanement indisponible. Reessaie dans un instant.';
    }

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return 'Le serveur met trop de temps a repondre. Reessaie dans un instant.';
    }
    if (error.type == DioExceptionType.connectionError) {
      return 'Connexion indisponible. Verifie internet puis reessaie.';
    }
    if (serverMessage != null) return serverMessage;
  }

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

String? _serverMessage(dynamic data) {
  if (data is! Map) return null;

  final message = data['message']?.toString().trim();
  final validation = data['data'];
  if (validation is Map && validation.isNotEmpty) {
    final first = validation.values.firstOrNull?.toString().trim();
    if (first != null && first.isNotEmpty) return first;
  }

  if (message == null || message.isEmpty) return null;
  return message;
}
