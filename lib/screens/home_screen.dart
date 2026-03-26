import "package:flutter/material.dart";
import "package:file_picker/file_picker.dart";
import "package:url_launcher/url_launcher.dart";
import "package:wikimemory/core/translator.dart";
import "package:wikimemory/core/functions.dart";
import "package:wikimemory/core/article_repository.dart";
import "package:wikimemory/models/article.dart";
import "package:wikimemory/widgets/views/title_view.dart";
import "package:wikimemory/widgets/views/history_view.dart";
import "package:wikimemory/widgets/views/quiz_view.dart";
import "package:wikimemory/widgets/cards/custom_card.dart";
import "package:wikimemory/widgets/cards/network_card.dart";
import "package:wikimemory/widgets/views/article_view.dart";

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ArticleRepository _repository = ArticleRepository();
  final TextEditingController _answerController = TextEditingController();

  List<Article> _articles = const <Article>[];
  Article? _dailyArticle;
  Article? _quizArticle;
  final List<DateTime> _excludes = <DateTime>[];
  String? _errorMessage;
  String? _quizFeedback;
  bool _showQuizAnswer = false;
  bool _isHistoryVisible = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadArticles();
  }

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  Future<void> _loadArticles() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final List<Article> articles = await _repository.syncArticles();
      _applyArticles(articles);
    } catch (_) {
      final List<Article> cachedArticles = await _repository.loadArticles();
      _applyArticles(cachedArticles, errorMessage: tr("home.networkError"));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Article? _findDailyArticle(List<Article> articles) {
    final DateTime today = DateTime.now();

    for (final Article article in articles) {
      if (isAtSameMomentAs(article.dateKey, today)) {
        return article;
      }
    }
    return null;
  }

  void _applyArticles(List<Article> articles, {String? errorMessage}) {
    final Article? todayArticle = _findDailyArticle(articles);

    setState(() {
      _articles = articles;
      _dailyArticle = todayArticle;
      _quizArticle = _pickQuizArticle();
      _quizFeedback = null;
      _showQuizAnswer = false;
      _answerController.clear();
      _errorMessage = errorMessage;
    });
  }

  Article? _pickQuizArticle() {
    final DateTime today = DateTime.now();
    final List<Article> candidates = _articles
      .where((Article article) => !isAtSameMomentAs(article.dateKey, today) && !_excludes.contains(article.dateKey))
      .toList();

    if (candidates.isEmpty) return null;

    return candidates.last;
  }

  void _checkAnswer() {
    final Article? quizArticle = _quizArticle;
    final String answer = _answerController.text.trim();

    if (quizArticle == null || answer.isEmpty) return;

    final bool isCorrect = answer.toLowerCase().trim() == quizArticle.title.toLowerCase().trim();

    if (isCorrect) {
      _excludes.add(quizArticle.dateKey);
    }

    setState(() {
      _quizFeedback = isCorrect ? tr("quiz.exact") : tr("quiz.incorrect");
      _showQuizAnswer = isCorrect;
    });
  }

  void _revealAnswer() {
    final Article? quizArticle = _quizArticle;

    if (quizArticle == null) return;

    _excludes.add(quizArticle.dateKey);
    setState(() {
      _showQuizAnswer = true;
      _quizFeedback ??= tr("quiz.revealed");
    });
  }

  void _nextQuestion() {
    setState(() {
      _quizArticle = _pickQuizArticle();
      _quizFeedback = null;
      _showQuizAnswer = false;
      _answerController.clear();
    });
  }

  Future<void> _showTransferSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Wrap(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.upload_file_outlined),
                title: Text(tr("transfer.importTitle")),
                subtitle: Text(tr("transfer.importSubtitle")),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _importArticles();
                },
              ),
              ListTile(
                leading: const Icon(Icons.download_outlined),
                title: Text(tr("transfer.exportTitle")),
                subtitle: Text(tr("transfer.exportSubtitle")),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _exportArticles();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr("app.title")),
        actions: <Widget>[
          IconButton(onPressed: _showTransferSheet, icon: const Icon(Icons.import_export), tooltip: tr("app.transferTooltip")),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadArticles,
          child: _isLoading && _articles.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                child: Column(
                    spacing: 20,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      if (_errorMessage != null)
                        NetworkCard(error: _errorMessage!),
                      TitleView(articleCount: _articles.length,),
                      CustomCard(title: tr("home.todaySectionTitle"), child: ArticleView(article: _dailyArticle, onPressed: _openArticle)),
                      CustomCard(
                        title: tr("home.quizSectionTitle") + "${_articles.length-_articles.indexOf(_quizArticle!)}/${_articles.length}", // Bug here
                        child: QuizView(
                          article: _quizArticle,
                          controller: _answerController,
                          feedback: _quizFeedback,
                          showAnswer: _showQuizAnswer,
                          onCheck: _checkAnswer,
                          onReveal: _revealAnswer,
                          onNext: _nextQuestion,
                        ),
                      ),
                      CustomCard(
                        title: tr("home.historySectionTitle"),
                        trailing: TextButton.icon(
                          onPressed: () => setState(() => _isHistoryVisible = !_isHistoryVisible),
                          icon: Icon(_isHistoryVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                          label: Text(_isHistoryVisible ? tr("home.hide") : tr("home.show")),
                        ),
                        child: HistoryView(articles: _articles, isVisible: _isHistoryVisible, onPressed: _openArticle),
                      ),
                    ],
                  ),
              ),
            ),
        ),
      ),
    );
  }

  Future<void> _openArticle(String url) async {
    final Uri uri = Uri.parse(url);
    try {
      await launchUrl(uri, mode: LaunchMode.platformDefault);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr("home.openArticleError"))));
    }
  }

  Future<void> _importArticles() async {
    final String? path = (await FilePicker.platform.pickFiles(
      allowMultiple: false,
      type: FileType.custom,
      allowedExtensions: <String>["json"],
    ))?.paths.first;
    if (path == null) return;
    try {
      final List<Article> result = await _repository.importArticles(path);
      _applyArticles(result);
      if (!mounted) return; 
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr("transfer.importedCount", params: <String, String>{ "count": result.length.toString()})),
        ),
      );
    } catch (e) {
     if (!mounted) return; 
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
        ),
      );
    }
  }

  Future<void> _exportArticles() async {
    final String? path = await FilePicker.platform.getDirectoryPath();
    if (path == null) return;
    await _repository.exportArticles(path);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr("transfer.copied"))));
  }
}
