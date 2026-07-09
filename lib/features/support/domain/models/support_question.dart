class SupportQuestion {
  final String id;
  final String subject;
  final String message;
  final String? answer;
  final String status;
  final bool publishedToFaq;
  final DateTime createdAt;
  final DateTime? answeredAt;

  const SupportQuestion({
    required this.id,
    required this.subject,
    required this.message,
    this.answer,
    required this.status,
    required this.publishedToFaq,
    required this.createdAt,
    this.answeredAt,
  });

  bool get isAnswered => status == 'ANSWERED';

  factory SupportQuestion.fromJson(Map<String, dynamic> json) {
    return SupportQuestion(
      id: json['id'] as String,
      subject: json['subject'] as String,
      message: json['message'] as String,
      answer: json['answer'] as String?,
      status: json['status'] as String,
      publishedToFaq: json['publishedToFaq'] as bool? ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
      answeredAt: json['answeredAt'] != null
          ? DateTime.parse(json['answeredAt'] as String)
          : null,
    );
  }
}

class FaqEntry {
  final String id;
  final String subject;
  final String answer;
  final DateTime answeredAt;

  const FaqEntry({
    required this.id,
    required this.subject,
    required this.answer,
    required this.answeredAt,
  });

  factory FaqEntry.fromJson(Map<String, dynamic> json) {
    return FaqEntry(
      id: json['id'] as String,
      subject: json['subject'] as String,
      answer: json['answer'] as String,
      answeredAt: DateTime.parse(json['answeredAt'] as String),
    );
  }
}
