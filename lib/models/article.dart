class Article {
  final DateTime dateKey;
  final String title;
  final String description;
  final String extract;
  final String imageUrl;
  final String articleUrl;

  const Article({required this.dateKey, required this.title, required this.description, required this.extract, required this.imageUrl, required this.articleUrl});

  factory Article.fromJson(Map<String, dynamic> json) {
    return Article(
      dateKey: DateTime.parse(json["dateKey"] as String),
      title: json["title"] as String? ?? "",
      description: json["description"] as String? ?? "",
      extract: json["extract"] as String? ?? "",
      imageUrl: json["imageUrl"] as String? ?? "",
      articleUrl: json["articleUrl"] as String? ?? "",
    );
  }

  Map<String, String> toJson() {
    return <String, String>{
      "dateKey": dateKey.toString(),
      "title": title,
      "description": description,
      "extract": extract,
      "imageUrl": imageUrl,
      "articleUrl": articleUrl,
    };
  }
}
