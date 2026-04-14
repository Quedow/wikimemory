import "package:flutter/material.dart";
import "package:file_picker/file_picker.dart";
import "package:url_launcher/url_launcher.dart";
import "package:wikimemory/style/translator.dart";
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
  final Set<DateTime> _quizExcludes = <DateTime>{};
  String? _quizFeedback;
  bool _showQuizAnswer = false;

  bool _isHistoryVisible = false;

  String? _errorMessage;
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
      _applyArticles(cachedArticles, errorMessage: "home_network_error".t());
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
    for (int index = _articles.length - 1; index >= 0; index--) {
      final Article article = _articles[index];
      if (!isAtSameMomentAs(article.dateKey, today) && !_quizExcludes.contains(article.dateKey)) {
        return article;
      }
    }
    return null;
  }

  void _checkAnswer() {
    final String answer = _answerController.text.trim();
    if (answer.isEmpty) return;

    Article? answerArticle;
    for (Article article in _articles) {
      if (!_quizExcludes.contains(article.dateKey) && normalize(article.title) == normalize(answer)) {
        answerArticle = article;
        break;
      }
    }

    final bool isCorrect = answerArticle != null;
    if (isCorrect) {
      _quizArticle = answerArticle;
      _quizExcludes.add(answerArticle.dateKey);
    }

    setState(() {
      _quizFeedback = isCorrect ? "quiz_correct".t() : "quiz_incorrect".t();
      _showQuizAnswer = isCorrect;
    });
  }

  void _revealAnswer() {
    final Article? quizArticle = _quizArticle;

    if (quizArticle == null) return;

    _quizExcludes.add(quizArticle.dateKey);
    setState(() {
      _showQuizAnswer = true;
      _quizFeedback ??= "quiz_abandon".t();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("app_title".t()),
        actions: <Widget>[
          IconButton(onPressed: _showTransferSheet, icon: const Icon(Icons.import_export)),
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
                      CustomCard(title: "daily_title".t(), child: ArticleView(article: _dailyArticle, onPressed: _openArticle)),
                      CustomCard(
                        title: "quiz_title".t(),
                        trailing: _articles.length > 1 ? Text("${_quizExcludes.length}/${_articles.length - 1}") : null,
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
                        title: "history_title".t(),
                        trailing: TextButton.icon(
                          onPressed: () => setState(() => _isHistoryVisible = !_isHistoryVisible),
                          icon: Icon(_isHistoryVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                          label: Text(_isHistoryVisible ? "history_hide".t() : "history_show".t()),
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("daily_open_error".t())));
    }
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
                leading: const Icon(Icons.upload_outlined),
                title: Text("transfer_import_title".t()),
                subtitle: Text("transfer_import_content".t()),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _importArticles();
                },
              ),
              ListTile(
                leading: const Icon(Icons.download_outlined),
                title: Text("transfer_export_title".t()),
                subtitle: Text("transfer_export_content".t()),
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

  Future<void> _importArticles() async {
    final String? path = (await FilePicker.platform.pickFiles(
      allowMultiple: false,
      type: FileType.custom,
      allowedExtensions: <String>["json"],
    ))?.paths.first;

    if (path == null) return;
    try {
      final List<Article> articles = await _repository.importArticles(path);
      _applyArticles(articles);
      if (!mounted) return; 
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("transfer_import_succeed".t(<int>[articles.length], articles.length))));
    } catch (_) {
     if (!mounted) return; 
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("transfer_import_failed".t())));
    }
  }

  Future<void> _exportArticles() async {
    final String? path = await FilePicker.platform.getDirectoryPath();
    if (path == null) return;
    try {
      await _repository.exportArticles(path);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("transfer_export_succeed".t())));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("transfer_export_failed".t())));
    }
  }
}
