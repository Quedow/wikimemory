import "dart:io";

import "package:intl/intl.dart";

final DateFormat _dateFormatter = DateFormat.yMMMMd(Platform.localeName);
final DateFormat _dateKeyFormatter = DateFormat("yyyy-MM-d");

String formateDate(DateTime date) => _dateFormatter.format(date);

String formateDateKey(DateTime date) => _dateKeyFormatter.format(date);

String getBackupDate() => DateFormat("dd-MM-yyyy_HH-mm-ss").format(DateTime.now());

bool isAtSameMomentAs(DateTime left, DateTime right) => left.year == right.year && left.month == right.month && left.day == right.day;

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

String normalize(String value) {
  String normalized = value.toLowerCase().trim();
  const Map<String, String> replacements = <String, String>{
    "\u00E0": "a",
    "\u00E1": "a",
    "\u00E2": "a",
    "\u00E3": "a",
    "\u00E4": "a",
    "\u00E5": "a",
    "\u00E7": "c",
    "\u00E8": "e",
    "\u00E9": "e",
    "\u00EA": "e",
    "\u00EB": "e",
    "\u00EC": "i",
    "\u00ED": "i",
    "\u00EE": "i",
    "\u00EF": "i",
    "\u00F1": "n",
    "\u00F2": "o",
    "\u00F3": "o",
    "\u00F4": "o",
    "\u00F5": "o",
    "\u00F6": "o",
    "\u00F9": "u",
    "\u00FA": "u",
    "\u00FB": "u",
    "\u00FC": "u",
    "\u00FD": "y",
    "\u00FF": "y",
    "\u0153": "oe",
    "\u00E6": "ae",
  };

  replacements.forEach((String pattern, String replacement) {
    normalized = normalized.replaceAll(pattern, replacement);
  });

  normalized = normalized.replaceAll(RegExp(r"[^a-z0-9]+"), " ");
  normalized = normalized.replaceAll(RegExp(r"\s+"), " ").trim();
  return normalized;
}
