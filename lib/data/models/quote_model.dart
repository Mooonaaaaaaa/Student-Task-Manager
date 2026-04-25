class QuoteModel {
  final String quote;
  final String author;

  QuoteModel({
    required this.quote,
    required this.author,
  });

  factory QuoteModel.fromJson(Map<String, dynamic> json) {
    return QuoteModel(
      quote: json['quote'] ?? json['q'] ?? 'No quote found',
      author: json['author'] ?? json['a'] ?? 'Unknown author',
    );
  }
}
