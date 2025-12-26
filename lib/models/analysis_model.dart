class AnalysisResult {
  final String resumeId;
  final double overallScore;
  final double atsScore;
  final double contentScore;
  final double keywordScore;
  final List<String> strengths;
  final List<String> improvements;
  final List<String> suggestions;
  final List<String> missingKeywords;
  final DateTime analyzedAt;

  AnalysisResult({
    required this.resumeId,
    required this.overallScore,
    required this.atsScore,
    required this.contentScore,
    required this.keywordScore,
    required this.strengths,
    required this.improvements,
    required this.suggestions,
    required this.missingKeywords,
    required this.analyzedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'resumeId': resumeId,
      'overallScore': overallScore,
      'atsScore': atsScore,
      'contentScore': contentScore,
      'keywordScore': keywordScore,
      'strengths': strengths,
      'improvements': improvements,
      'suggestions': suggestions,
      'missingKeywords': missingKeywords,
      'analyzedAt': analyzedAt.toIso8601String(),
    };
  }

  static AnalysisResult fromJson(Map<String, dynamic> json) {
    return AnalysisResult(
      resumeId: json['resumeId'],
      overallScore: json['overallScore'].toDouble(),
      atsScore: json['atsScore'].toDouble(),
      contentScore: json['contentScore'].toDouble(),
      keywordScore: json['keywordScore'].toDouble(),
      strengths: List<String>.from(json['strengths']),
      improvements: List<String>.from(json['improvements']),
      suggestions: List<String>.from(json['suggestions']),
      missingKeywords: List<String>.from(json['missingKeywords']),
      analyzedAt: DateTime.parse(json['analyzedAt']),
    );
  }
}

class SkillAnalysis {
  final String skill;
  final double relevance;
  final int frequency;
  final bool isInDemand;

  SkillAnalysis({
    required this.skill,
    required this.relevance,
    required this.frequency,
    required this.isInDemand,
  });
}