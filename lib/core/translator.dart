import "dart:convert";

import "package:flutter/services.dart";

class Translator {
  Translator._();

  static final Translator instance = Translator._();
  static const String _assetPath = "assets/strings/fr.json";

  late Map<String, dynamic> _data;

  Future<void> load() async {
    final String rawJson = await rootBundle.loadString(_assetPath);
    _data = jsonDecode(rawJson) as Map<String, dynamic>;
  }

  String text(String key, {Map<String, String> params = const <String, String>{}}) {
    final dynamic value = _resolve(key);
    if (value is! String) {
      throw StateError('String key "$key" is missing or is not a string.');
    }

    String result = value;
    params.forEach((String paramKey, String paramValue) {
      result = result.replaceAll("{$paramKey}", paramValue);
    });
    return result;
  }

  List<String> list(String key) {
    final dynamic value = _resolve(key);
    if (value is! List<dynamic>) {
      throw StateError('String key "$key" is missing or is not a list.');
    }

    return value.map((dynamic item) => item.toString()).toList(growable: false);
  }

  dynamic _resolve(String key) {
    dynamic current = _data;
    for (final String segment in key.split(".")) {
      if (current is Map<String, dynamic> && current.containsKey(segment)) {
        current = current[segment];
      } else {
        throw StateError('Missing string key "$key".');
      }
    }
    return current;
  }
}

String tr(String key, {Map<String, String> params = const <String, String>{}}) {
  return Translator.instance.text(key, params: params);
}

List<String> trList(String key) {
  return Translator.instance.list(key);
}
