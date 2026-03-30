import "dart:convert";
import "dart:io";

import "package:http/http.dart" as http;
import "package:shared_preferences/shared_preferences.dart";
import "package:wikimemory/style/translator.dart";
import "package:wikimemory/core/functions.dart";
import "package:wikimemory/models/article.dart";

const String articlesKey = "SAVED_ARTICLES";

class ArticleRepository {
  static const int _maxAttempts = 3;
  static final Uri _baseUri = Uri.parse("https://fr.wikipedia.org/api/rest_v1/page/random/summary");

  Future<List<Article>> loadArticles() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(articlesKey);
    if (raw == null || raw.isEmpty) return const <Article>[];

    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) return const <Article>[];

      final List<Article> articles = decoded
          .whereType<Map<String, dynamic>>()
          .map(Article.fromJson)
          .toList();

      return articles;
    } catch (_) {
      return const <Article>[];
    }
  }

  Future<List<Article>> syncArticles() async {
    final List<Article> articles = await loadArticles();

    final Set<DateTime> keys = <DateTime>{for (final Article article in articles) dateOnly(article.dateKey)};
    final DateTime today = dateOnly(DateTime.now());

    DateTime? latestDate;
    for (final Article article in articles) {
      final DateTime articleDate = dateOnly(article.dateKey);
      if (latestDate == null || articleDate.isAfter(latestDate)) {
        latestDate = articleDate;
      }
    }
  
    DateTime target = latestDate ?? today;
    bool hasChanges = false;
    if (latestDate != null) {
      target =  DateTime(latestDate.year, latestDate.month, latestDate.day + 1);
    }

    final List<Article> updated = <Article>[...articles];
    while (!target.isAfter(today)) {
      final DateTime key = dateOnly(target);

      if (!keys.contains(key)) {
        updated.add(await _fetchRandomArticle(target));
        keys.add(key);
        hasChanges = true;
      }
      target = target.add(const Duration(days: 1));
    }
    if (!hasChanges) return articles;
    return _saveArticles(updated);
  }

  Future<Article> _fetchRandomArticle(DateTime dateKey) async {
    Object? error;
    for (int attempt = 1; attempt <= _maxAttempts; attempt++) {
      try {
        final http.Response response = await http.get(
          _baseUri,
          headers: const <String, String>{
            "accept": "application/json",
            "user-agent": "WikiMemory/1.0 (Flutter app)",
          },
        );

        if (response.statusCode != 200) {
          throw Exception("repository_status_error".t(<int>[response.statusCode]));
        }

        final Map<String, dynamic> data = jsonDecode(response.body) as Map<String, dynamic>;

        final String type = (data["type"] as String? ?? "").trim();
        final String title = (data["title"] as String? ?? "").trim();
        final String extract = (data["extract"] as String? ?? "").trim();

        if (type != "standard" || title.isEmpty || extract.isEmpty) continue;

        final String description = (data["description"] as String? ?? "").trim();
        final Map<String, dynamic>? thumbnail = data["thumbnail"] as Map<String, dynamic>?;
        final Map<String, dynamic>? contentUrls = data["content_urls"] as Map<String, dynamic>?;
        final Map<String, dynamic>? desktop = contentUrls?["desktop"] as Map<String, dynamic>?;

        return Article(
          dateKey: dateOnly(dateKey),
          title: title,
          description: description,
          extract: extract,
          imageUrl: (thumbnail?["source"] as String? ?? "").trim(),
          articleUrl: (desktop?["page"] as String? ?? "").trim(),
        );
      } catch (e) {
        error = e;
      }
    }
    throw Exception("repository_fetch_error".t(<String>[error.toString()]));
  }

  Future<List<Article>> _saveArticles(List<Article> articles) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<Article> sorted = _sortByDateDesc(articles);
    final String encoded = jsonEncode(sorted.map((Article article) => article.toJson()).toList());
    await prefs.setString(articlesKey, encoded);
    return sorted;
  }

  List<Article> _sortByDateDesc(List<Article> articles) {
    final List<Article> result = <Article>[...articles];
    result.sort((Article a, Article b) => b.dateKey.compareTo(a.dateKey));
    return result;
  }

  Future<void> exportArticles(String path) async {
    final List<Article> articles = await loadArticles();

    final List<Map<String, dynamic>> jsonList = articles.map((Article article) => article.toJson()).toList();
    final String jsonString = jsonEncode(jsonList);

    final File file = File("$path/wikimemory_backup_${getBackupDate()}.json");
    await file.writeAsString(jsonString);
  }

  Future<List<Article>> importArticles(String path) async {
    final File file = File(path);

    if (!await file.exists()) throw Exception("File not found");

    final String jsonString = await file.readAsString();
    final Object? decoded = jsonDecode(jsonString);

    if (decoded is! List) throw Exception("Invalid JSON format");

    final List<Article> imported = decoded
        .whereType<Map<String, dynamic>>()
        .map(Article.fromJson)
        .toList();

    return _saveArticles(imported);
  }
}
