import "package:flutter/material.dart";
import "package:wikimemory/core/translator.dart";

class TitleView extends StatelessWidget {
  final int articleCount;

  const TitleView({super.key, required this.articleCount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(colors: <Color>[Color(0xFF12324A), Color(0xFF28516B)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 15,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: const Color(0x24FFFFFF), borderRadius: BorderRadius.circular(999)),
            child: Text(
              articleCount <= 1 ? tr("hero.startLabel") : tr("hero.countLabel", params: <String, String>{"count": articleCount.toString()}),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            tr("hero.headline"),
            style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700, height: 1.15),
          ),
          Text(
            articleCount > 1 ? tr("hero.withHistory") : tr("hero.withoutHistory"),
            style: const TextStyle(color: Color(0xDBFFFFFF), fontSize: 15, height: 1.45),
          ),
        ],
      ),
    );
  }
}
