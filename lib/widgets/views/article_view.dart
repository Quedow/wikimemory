import "package:flutter/material.dart";
import "package:url_launcher/url_launcher.dart";
import "package:wikimemory/core/translator.dart";
import "package:wikimemory/core/functions.dart";
import "package:wikimemory/models/article.dart";
import "package:wikimemory/widgets/components/pill.dart";

class ArticleView extends StatelessWidget {
  final Article? article;

  const ArticleView({super.key, required this.article});

  @override
  Widget build(BuildContext context) {
    final Article? currentArticle = article;

    if (currentArticle == null) {
      return Text(tr("today.empty"), style: const TextStyle(height: 1.5));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: <Widget>[
        if (currentArticle.imageUrl.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.network(
                currentArticle.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (BuildContext context, Object error, StackTrace? stackTrace) {
                  return Container(color: const Color(0xFFEDE6D9), alignment: Alignment.center, child: const Icon(Icons.image_not_supported_outlined, size: 50));
                },
              ),
            ),
          ),
        Pill(label: formateDate(currentArticle.dateKey)),
        Text(
          currentArticle.title,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, height: 1.15),
        ),
        if (currentArticle.description.isNotEmpty)
          Text(
            currentArticle.description,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF9A6700)),
          ),
        Text(currentArticle.extract, style: const TextStyle(fontSize: 16, height: 1.55)),
        if (currentArticle.articleUrl.isNotEmpty)
          FilledButton.tonalIcon(
            onPressed: () => _openArticle(context, currentArticle.articleUrl),
            icon: const Icon(Icons.open_in_new),
            label: Text(tr("today.open")),
          ),
      ],
    );
  }

  Future<void> _openArticle(BuildContext context, String url) async {
    final Uri uri = Uri.parse(url);
    try {
      await launchUrl(uri, mode: LaunchMode.platformDefault);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr("home.openArticleError"))));
    }
  }
}
