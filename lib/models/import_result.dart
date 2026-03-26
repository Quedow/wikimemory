import "package:wikimemory/models/article.dart";

class ImportResult {
  final List<Article> articles;
  final int importedCount;

  const ImportResult({required this.articles, required this.importedCount});
}
