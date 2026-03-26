import "package:flutter/material.dart";
import "package:wikimemory/core/translator.dart";
import "package:wikimemory/core/functions.dart";
import "package:wikimemory/models/article.dart";
import "package:wikimemory/widgets/components/pill.dart";

class QuizView extends StatelessWidget {
  final Article? article;
  final TextEditingController controller;
  final String? feedback;
  final bool showAnswer;
  final VoidCallback onCheck;
  final VoidCallback onReveal;
  final VoidCallback onNext;

  const QuizView({super.key, required this.article, required this.controller, required this.feedback, required this.showAnswer, required this.onCheck, required this.onReveal, required this.onNext});

  @override
  Widget build(BuildContext context) {
    final Article? quizArticle = article;

    if (quizArticle == null) {
      return Text(tr("quiz.emptyState"), style: const TextStyle(height: 1.5));
    }

    final Color feedbackColor = showAnswer ? const Color(0xFF0F766E) : const Color(0xFF9A3412);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 15,
      children: <Widget>[
        Pill(label: tr("quiz.questionDate", params: <String, String>{"date": formateDate(quizArticle.dateKey)})),
        TextField(
          controller: controller,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => onCheck(),
          decoration: InputDecoration(labelText: tr("quiz.answerLabel"), hintText: tr("quiz.answerHint")),
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: <Widget>[
            FilledButton(onPressed: onCheck, child: Text(tr("quiz.check"))),
            OutlinedButton(onPressed: onReveal, child: Text(tr("quiz.reveal"))),
            TextButton(onPressed: onNext, child: Text(tr("quiz.other"))),
          ],
        ),
        if (feedback != null)
          Text(feedback!, style: TextStyle(color: feedbackColor, fontWeight: FontWeight.w700)),
        if (showAnswer)
          Text(
            tr("quiz.answerTitle", params: <String, String>{"title": quizArticle.title}),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
      ],
    );
  }
}
