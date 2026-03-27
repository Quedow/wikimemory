import "dart:convert";
import "dart:io";

import "package:intl/date_symbol_data_local.dart";
import "package:flutter/services.dart";

class Translator {
  static late Map<String, dynamic> _keys;
  static String defaultLocalName = "fr_FR";

  static Future<void> load() async {
    await initializeDateFormatting(Platform.localeName);

    String jsonString;
    try {
      jsonString = await rootBundle.loadString("assets/i18n/${Platform.localeName}.json");
    } catch (e) {
      jsonString = await rootBundle.loadString("assets/i18n/$defaultLocalName.json");
    }
    _keys = json.decode(jsonString);
  }

  static String translate(String key, [List<Object> args = const <Object>[], int? count]) {
    final Object raw = _keys[key] ?? key;

    String content;
    if (raw is String) {
      content = raw;
    } else if (raw is List) {
      final List<String> contents = raw.whereType<String>().toList();
      if (contents.isEmpty || count == null) return key;

      final int absCount = count.abs();
      final int index = absCount <= 1 ? absCount : 2;
      if (index >= contents.length) return key;
      content = contents[index];
    } else {
      return key;
    }

    for (int i = 0; i < args.length; i++) {
      content = content.replaceAll("{$i}", args[i].toString());
    }
    return content;
  }
}

extension StringTranslation on String {
  String t([List<Object> args = const <Object>[], int? count]) {
    return Translator.translate(this, args, count);
  }
}