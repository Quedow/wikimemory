import "dart:math" as math;

import "package:flutter/material.dart";
import "package:wikimemory/core/functions.dart";
import "package:wikimemory/style/translator.dart";
import "package:wikimemory/models/article.dart";

class HistoryView extends StatelessWidget {
  final List<Article> articles;
  final bool isVisible;
  final void Function(String url) onPressed;

  const HistoryView({super.key, required this.articles, required this.isVisible, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    if (!isVisible) {
      return Text("history_hidden".t(), style: const TextStyle(height: 1.5));
    }

    if (articles.isEmpty) {
      return Text("history_empty".t(), style: const TextStyle(height: 1.5));
    }

    DateTime now = DateTime.now();
    final double height = math.min(articles.length * 88.0, 420.0);
    return SizedBox(
      height: height,
      child: ListView.separated(
        itemCount: articles.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (BuildContext context, int index) {
          final Article article = articles[index];
          final bool isToday = isAtSameMomentAs(article.dateKey, now);

          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: isToday ? const Color(0xFF154360) : const Color(0xFFEDE6D9),
              foregroundColor: isToday ? Colors.white : const Color(0xFF154360),
              child: Text(article.dateKey.day.toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            title: Text(article.title, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(formateDate(article.dateKey), style: const TextStyle(height: 1.4)),
            trailing: article.articleUrl.isNotEmpty
              ? IconButton(onPressed: () => onPressed(article.articleUrl), icon: const Icon(Icons.open_in_new), visualDensity: VisualDensity.compact, style: IconButton.styleFrom(shape: const CircleBorder()))
              : null,
          );
        },
      ),
    );
  }
}
