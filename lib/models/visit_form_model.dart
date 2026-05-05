class VisitFormTemplate {
  final String id;
  final String name;
  final String? description;
  final bool isActive;
  final bool isDefault;
  final List<VisitFormQuestion> questions;

  VisitFormTemplate({
    required this.id,
    required this.name,
    this.description,
    required this.isActive,
    required this.isDefault,
    required this.questions,
  });

  factory VisitFormTemplate.fromJson(Map<String, dynamic> json) {
    return VisitFormTemplate(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'],
      isActive: json['isActive'] ?? true,
      isDefault: json['isDefault'] ?? false,
      questions: (json['questions'] as List<dynamic>?)
              ?.map((q) => VisitFormQuestion.fromJson(q))
              .toList() ??
          [],
    );
  }
}

class VisitFormQuestion {
  final String id;
  final String question;
  final QuestionType questionType;
  final List<String> options;
  final bool isRequired;
  final int sortOrder;
  final String? placeholder;
  final String? helpText;

  VisitFormQuestion({
    required this.id,
    required this.question,
    required this.questionType,
    required this.options,
    required this.isRequired,
    required this.sortOrder,
    this.placeholder,
    this.helpText,
  });

  factory VisitFormQuestion.fromJson(Map<String, dynamic> json) {
    return VisitFormQuestion(
      id: json['id'] ?? '',
      question: json['question'] ?? '',
      questionType: QuestionType.fromString(json['questionType'] ?? 'text'),
      options: (json['options'] as List<dynamic>?)?.cast<String>() ?? [],
      isRequired: json['isRequired'] ?? false,
      sortOrder: json['sortOrder'] ?? 0,
      placeholder: json['placeholder'],
      helpText: json['helpText'],
    );
  }
}

enum QuestionType {
  text,
  textarea,
  radio,
  checkbox,
  dropdown,
  number,
  date,
  rating;

  static QuestionType fromString(String value) {
    switch (value) {
      case 'text':
        return QuestionType.text;
      case 'textarea':
        return QuestionType.textarea;
      case 'radio':
        return QuestionType.radio;
      case 'checkbox':
        return QuestionType.checkbox;
      case 'dropdown':
        return QuestionType.dropdown;
      case 'number':
        return QuestionType.number;
      case 'date':
        return QuestionType.date;
      case 'rating':
        return QuestionType.rating;
      default:
        return QuestionType.text;
    }
  }
}

class FormAnswer {
  final String questionId;
  String? answer;
  List<String>? answerArray;

  FormAnswer({
    required this.questionId,
    this.answer,
    this.answerArray,
  });

  Map<String, dynamic> toJson() {
    return {
      'questionId': questionId,
      if (answer != null) 'answer': answer,
      if (answerArray != null && answerArray!.isNotEmpty) 'answerArray': answerArray,
    };
  }
}
