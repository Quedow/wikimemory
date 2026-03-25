import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  runApp(const WikiMemoryApp());
}

class WikiMemoryApp extends StatelessWidget {
  const WikiMemoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF154360);
    const background = Color(0xFFF5EFE2);
    const surface = Colors.white;

    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.light,
        ).copyWith(
          surface: surface,
          primary: seed,
          secondary: const Color(0xFFC17C29),
        );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'WikiMemory',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: background,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: Color(0xFF0F172A),
        ),
        cardTheme: const CardThemeData(
          color: surface,
          elevation: 0,
          margin: EdgeInsets.zero,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF8F5EE),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
        ),
      ),
      home: const WikiMemoryHomePage(),
    );
  }
}

class WikiMemoryHomePage extends StatefulWidget {
  const WikiMemoryHomePage({super.key});

  @override
  State<WikiMemoryHomePage> createState() => _WikiMemoryHomePageState();
}

class _WikiMemoryHomePageState extends State<WikiMemoryHomePage> {
  final WikiMemoryRepository _repository = WikiMemoryRepository();
  final TextEditingController _answerController = TextEditingController();
  final Random _random = Random();

  List<StoredArticle> _articles = const [];
  StoredArticle? _todayArticle;
  StoredArticle? _quizArticle;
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
      final articles = await _repository.syncArticles();
      final todayKey = formatDateKey(DateTime.now());
      StoredArticle? todayArticle;

      for (final article in articles) {
        if (article.dateKey == todayKey) {
          todayArticle = article;
          break;
        }
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _articles = articles;
        _todayArticle = todayArticle;
        _quizArticle = _pickQuizArticle(articles);
        _quizFeedback = null;
        _showQuizAnswer = false;
        _answerController.clear();
      });
    } catch (_) {
      final cachedArticles = await _repository.loadArticles();

      if (!mounted) {
        return;
      }

      final todayKey = formatDateKey(DateTime.now());
      StoredArticle? todayArticle;

      for (final article in cachedArticles) {
        if (article.dateKey == todayKey) {
          todayArticle = article;
          break;
        }
      }

      setState(() {
        _articles = cachedArticles;
        _todayArticle = todayArticle;
        _quizArticle = _pickQuizArticle(cachedArticles);
        _quizFeedback = null;
        _showQuizAnswer = false;
        _answerController.clear();
        _errorMessage =
            'Impossible de contacter Wikipedia. Les donnees locales restent disponibles.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  StoredArticle? _pickQuizArticle(
    List<StoredArticle> articles, {
    StoredArticle? exclude,
  }) {
    final todayKey = formatDateKey(DateTime.now());
    final candidates = articles
        .where((article) => article.dateKey != todayKey)
        .toList();

    if (candidates.isEmpty) {
      return null;
    }

    if (exclude != null && candidates.length > 1) {
      candidates.removeWhere((article) => article.dateKey == exclude.dateKey);
    }

    return candidates[_random.nextInt(candidates.length)];
  }

  void _checkAnswer() {
    final quizArticle = _quizArticle;
    final answer = _answerController.text.trim();

    if (quizArticle == null || answer.isEmpty) {
      return;
    }

    final isCorrect =
        normalizeTitle(answer) == normalizeTitle(quizArticle.title);

    setState(() {
      _quizFeedback = isCorrect
          ? 'Titre exact.'
          : 'Titre incorrect. Tu peux reessayer ou afficher la reponse.';
      _showQuizAnswer = isCorrect;
    });
  }

  void _revealAnswer() {
    setState(() {
      _showQuizAnswer = true;
      _quizFeedback ??= 'Reponse affichee.';
    });
  }

  void _nextQuestion() {
    setState(() {
      _quizArticle = _pickQuizArticle(_articles, exclude: _quizArticle);
      _quizFeedback = null;
      _showQuizAnswer = false;
      _answerController.clear();
    });
  }

  Future<void> _openTodayArticle() async {
    final articleUrl = _todayArticle?.articleUrl;
    if (articleUrl == null || articleUrl.isEmpty) {
      return;
    }

    final uri = Uri.tryParse(articleUrl);
    if (uri == null) {
      return;
    }
    final opened = await launchUrl(uri);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Impossible d'ouvrir le lien de l'article."),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('WikiMemory')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadArticles,
          child: _isLoading && _articles.isEmpty
              ? ListView(
                  padding: const EdgeInsets.all(24),
                  children: const [
                    SizedBox(height: 180),
                    Center(child: CircularProgressIndicator()),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  children: [
                    _HeroPanel(
                      articleCount: _articles.length,
                      hasHistory: _articles.length > 1,
                    ),
                    const SizedBox(height: 20),
                    if (_errorMessage != null) ...[
                      _StatusCard(message: _errorMessage!),
                      const SizedBox(height: 20),
                    ],
                    _SectionCard(
                      title: 'Article du jour',
                      trailing: FilledButton.tonalIcon(
                        onPressed: _isLoading ? null : _loadArticles,
                        icon: const Icon(Icons.sync),
                        label: const Text('Verifier'),
                      ),
                      child: _TodayArticleView(
                        article: _todayArticle,
                        onOpenArticle: _openTodayArticle,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _SectionCard(
                      title: 'Quiz memoire',
                      child: _QuizView(
                        article: _quizArticle,
                        controller: _answerController,
                        feedback: _quizFeedback,
                        showAnswer: _showQuizAnswer,
                        onCheck: _checkAnswer,
                        onReveal: _revealAnswer,
                        onNext: _nextQuestion,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _SectionCard(
                      title: 'Historique sauvegarde',
                      trailing: TextButton.icon(
                        onPressed: () {
                          setState(() {
                            _isHistoryVisible = !_isHistoryVisible;
                          });
                        },
                        icon: Icon(
                          _isHistoryVisible
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                        label: Text(_isHistoryVisible ? 'Masquer' : 'Afficher'),
                      ),
                      child: _HistorySection(
                        isVisible: _isHistoryVisible,
                        articles: _articles,
                        todayKey: formatDateKey(DateTime.now()),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _HeroPanel extends StatelessWidget {
  const _HeroPanel({required this.articleCount, required this.hasHistory});

  final int articleCount;
  final bool hasHistory;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF12324A), Color(0xFF28516B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0x24FFFFFF),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              articleCount <= 1
                  ? 'Demarrage'
                  : '$articleCount articles enregistres',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            "Un article Wikipedia par jour. Le lendemain, il faut s'en souvenir.",
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            hasHistory
                ? "Le quiz pioche dans les jours precedents sauvegardes sur l'appareil."
                : "Le quiz se debloque automatiquement des que l'historique contient au moins un jour precedent.",
            style: const TextStyle(
              color: Color(0xDBFFFFFF),
              fontSize: 15,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child, this.trailing});

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 18),
            child,
          ],
        ),
      ),
    );
  }
}

class _TodayArticleView extends StatelessWidget {
  const _TodayArticleView({required this.article, required this.onOpenArticle});

  final StoredArticle? article;
  final VoidCallback onOpenArticle;

  @override
  Widget build(BuildContext context) {
    final currentArticle = article;

    if (currentArticle == null) {
      return const Text(
        "Aucun article disponible pour aujourd'hui.",
        style: TextStyle(height: 1.5),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (currentArticle.imageUrl.isNotEmpty) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.network(
                currentArticle.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: const Color(0xFFEDE6D9),
                    alignment: Alignment.center,
                    child: const Icon(Icons.image_not_supported_outlined),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        _DatePill(label: displayDate(currentArticle.dateKey)),
        const SizedBox(height: 14),
        Text(
          currentArticle.title,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            height: 1.15,
          ),
        ),
        if (currentArticle.description.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            currentArticle.description,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF9A6700),
            ),
          ),
        ],
        const SizedBox(height: 14),
        Text(
          currentArticle.extract,
          style: const TextStyle(fontSize: 16, height: 1.55),
        ),
        const SizedBox(height: 16),
        FilledButton.tonalIcon(
          onPressed: currentArticle.articleUrl.isEmpty ? null : onOpenArticle,
          icon: const Icon(Icons.open_in_new),
          label: const Text("Ouvrir l'article"),
        ),
      ],
    );
  }
}

class _QuizView extends StatelessWidget {
  const _QuizView({
    required this.article,
    required this.controller,
    required this.feedback,
    required this.showAnswer,
    required this.onCheck,
    required this.onReveal,
    required this.onNext,
  });

  final StoredArticle? article;
  final TextEditingController controller;
  final String? feedback;
  final bool showAnswer;
  final VoidCallback onCheck;
  final VoidCallback onReveal;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final quizArticle = article;

    if (quizArticle == null) {
      return const Text(
        "Pas encore de question: il faut au moins deux jours d'articles enregistres.",
        style: TextStyle(height: 1.5),
      );
    }

    final feedbackColor = showAnswer
        ? const Color(0xFF0F766E)
        : const Color(0xFF9A3412);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DatePill(label: 'Article du ${displayDate(quizArticle.dateKey)}'),
        const SizedBox(height: 16),
        TextField(
          controller: controller,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => onCheck(),
          decoration: const InputDecoration(
            labelText: 'Quel etait le titre ?',
            hintText: "Saisis le titre exact de l'article",
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            FilledButton(onPressed: onCheck, child: const Text('Verifier')),
            OutlinedButton(
              onPressed: onReveal,
              child: const Text('Voir la reponse'),
            ),
            TextButton(onPressed: onNext, child: const Text('Autre article')),
          ],
        ),
        if (feedback != null) ...[
          const SizedBox(height: 16),
          Text(
            feedback!,
            style: TextStyle(color: feedbackColor, fontWeight: FontWeight.w700),
          ),
        ],
        if (showAnswer) ...[
          const SizedBox(height: 8),
          Text(
            'Titre: ${quizArticle.title}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ],
      ],
    );
  }
}

class _HistorySection extends StatelessWidget {
  const _HistorySection({
    required this.isVisible,
    required this.articles,
    required this.todayKey,
  });

  final bool isVisible;
  final List<StoredArticle> articles;
  final String todayKey;

  @override
  Widget build(BuildContext context) {
    if (!isVisible) {
      return const Text(
        'Historique masque. Utilise le bouton pour l afficher.',
        style: TextStyle(height: 1.5),
      );
    }

    return _HistoryView(articles: articles, todayKey: todayKey);
  }
}

class _HistoryView extends StatelessWidget {
  const _HistoryView({required this.articles, required this.todayKey});

  final List<StoredArticle> articles;
  final String todayKey;

  @override
  Widget build(BuildContext context) {
    if (articles.isEmpty) {
      return const Text(
        'Aucun article sauvegarde pour le moment.',
        style: TextStyle(height: 1.5),
      );
    }

    return Column(
      children: [
        for (final article in articles) ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: article.dateKey == todayKey
                  ? const Color(0xFF154360)
                  : const Color(0xFFEDE6D9),
              foregroundColor: article.dateKey == todayKey
                  ? Colors.white
                  : const Color(0xFF154360),
              child: Text(
                article.dateKey.substring(8, 10),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            title: Text(
              article.title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              displayDate(article.dateKey),
              style: const TextStyle(height: 1.4),
            ),
            trailing: article.dateKey == todayKey
                ? const Icon(Icons.today_rounded)
                : null,
          ),
          if (article != articles.last) const Divider(height: 1),
        ],
      ],
    );
  }
}

class _DatePill extends StatelessWidget {
  const _DatePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF1E9DB),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF154360),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF2E6),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded, color: Color(0xFF9A3412)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Color(0xFF7C2D12), height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class StoredArticle {
  const StoredArticle({
    required this.dateKey,
    required this.title,
    required this.description,
    required this.extract,
    required this.imageUrl,
    required this.articleUrl,
  });

  final String dateKey;
  final String title;
  final String description;
  final String extract;
  final String imageUrl;
  final String articleUrl;

  factory StoredArticle.fromJson(Map<String, dynamic> json) {
    return StoredArticle(
      dateKey: json['dateKey'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      extract: json['extract'] as String? ?? '',
      imageUrl: json['imageUrl'] as String? ?? '',
      articleUrl: json['articleUrl'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dateKey': dateKey,
      'title': title,
      'description': description,
      'extract': extract,
      'imageUrl': imageUrl,
      'articleUrl': articleUrl,
    };
  }
}

class WikiMemoryRepository {
  static const String _storageKey = 'wikimemory_saved_articles';
  static const int _maxFetchAttempts = 6;
  static final Uri _randomArticleUri = Uri.parse(
    'https://fr.wikipedia.org/api/rest_v1/page/random/summary',
  );

  Future<List<StoredArticle>> loadArticles() async {
    final prefs = await SharedPreferences.getInstance();
    final rawJson = prefs.getString(_storageKey);

    if (rawJson == null || rawJson.isEmpty) {
      return const [];
    }

    try {
      final decoded = jsonDecode(rawJson) as List<dynamic>;
      final articles = decoded
          .map(
            (entry) => StoredArticle.fromJson(
              Map<String, dynamic>.from(entry as Map<dynamic, dynamic>),
            ),
          )
          .toList();
      return _sortArticles(articles);
    } catch (_) {
      return const [];
    }
  }

  Future<List<StoredArticle>> syncArticles() async {
    final prefs = await SharedPreferences.getInstance();
    final articles = await loadArticles();
    final updated = [...articles];
    final existingDates = {for (final article in updated) article.dateKey};
    final today = DateUtils.dateOnly(DateTime.now());

    DateTime cursor;
    if (updated.isEmpty) {
      cursor = today;
    } else {
      cursor = DateTime.parse(
        updated.first.dateKey,
      ).add(const Duration(days: 1));
    }

    while (!cursor.isAfter(today)) {
      final dateKey = formatDateKey(cursor);
      if (!existingDates.contains(dateKey)) {
        updated.add(await _fetchRandomArticle(dateKey));
        existingDates.add(dateKey);
      }
      cursor = cursor.add(const Duration(days: 1));
    }

    final sortedArticles = _sortArticles(updated);
    await prefs.setString(
      _storageKey,
      jsonEncode(sortedArticles.map((article) => article.toJson()).toList()),
    );
    return sortedArticles;
  }

  Future<StoredArticle> _fetchRandomArticle(String dateKey) async {
    Object? lastError;

    for (var attempt = 0; attempt < _maxFetchAttempts; attempt++) {
      try {
        final response = await http.get(
          _randomArticleUri,
          headers: const {
            'accept': 'application/json',
            'user-agent': 'WikiMemory/1.0 (Flutter app)',
          },
        );

        if (response.statusCode != 200) {
          throw Exception('Wikipedia a renvoye ${response.statusCode}.');
        }

        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final articleType = data['type'] as String? ?? '';
        final title = (data['title'] as String? ?? '').trim();
        final extract = (data['extract'] as String? ?? '').trim();

        if (articleType != 'standard' || title.isEmpty || extract.isEmpty) {
          continue;
        }

        final description = (data['description'] as String? ?? '').trim();
        final thumbnail = data['thumbnail'] as Map<String, dynamic>?;
        final contentUrls = data['content_urls'] as Map<String, dynamic>?;
        final desktopUrls = contentUrls?['desktop'] as Map<String, dynamic>?;

        return StoredArticle(
          dateKey: dateKey,
          title: title,
          description: description,
          extract: extract,
          imageUrl: (thumbnail?['source'] as String? ?? '').trim(),
          articleUrl: (desktopUrls?['page'] as String? ?? '').trim(),
        );
      } catch (error) {
        lastError = error;
      }
    }

    throw Exception(
      'Impossible de recuperer un article Wikipedia. Derniere erreur: $lastError',
    );
  }

  List<StoredArticle> _sortArticles(List<StoredArticle> articles) {
    final sortedArticles = [...articles];
    sortedArticles.sort((left, right) => right.dateKey.compareTo(left.dateKey));
    return sortedArticles;
  }
}

String formatDateKey(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

String displayDate(String dateKey) {
  final date = DateTime.parse(dateKey);
  const weekdays = [
    'lundi',
    'mardi',
    'mercredi',
    'jeudi',
    'vendredi',
    'samedi',
    'dimanche',
  ];
  const months = [
    'janvier',
    'fevrier',
    'mars',
    'avril',
    'mai',
    'juin',
    'juillet',
    'aout',
    'septembre',
    'octobre',
    'novembre',
    'decembre',
  ];

  return '${weekdays[date.weekday - 1]} ${date.day} ${months[date.month - 1]} ${date.year}';
}

String normalizeTitle(String value) {
  var normalized = value.toLowerCase().trim();
  const replacements = {
    '\u00E0': 'a',
    '\u00E1': 'a',
    '\u00E2': 'a',
    '\u00E3': 'a',
    '\u00E4': 'a',
    '\u00E5': 'a',
    '\u00E7': 'c',
    '\u00E8': 'e',
    '\u00E9': 'e',
    '\u00EA': 'e',
    '\u00EB': 'e',
    '\u00EC': 'i',
    '\u00ED': 'i',
    '\u00EE': 'i',
    '\u00EF': 'i',
    '\u00F1': 'n',
    '\u00F2': 'o',
    '\u00F3': 'o',
    '\u00F4': 'o',
    '\u00F5': 'o',
    '\u00F6': 'o',
    '\u00F9': 'u',
    '\u00FA': 'u',
    '\u00FB': 'u',
    '\u00FC': 'u',
    '\u00FD': 'y',
    '\u00FF': 'y',
    '\u0153': 'oe',
    '\u00E6': 'ae',
  };

  replacements.forEach((pattern, replacement) {
    normalized = normalized.replaceAll(pattern, replacement);
  });

  normalized = normalized.replaceAll(RegExp(r'[^a-z0-9]+'), ' ');
  normalized = normalized.replaceAll(RegExp(r'\s+'), ' ').trim();
  return normalized;
}
