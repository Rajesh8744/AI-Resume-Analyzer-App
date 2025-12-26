class ResumeModel {
  final String id;
  final String fileName;
  final String filePath;
  final DateTime uploadedAt;
  final Map<String, dynamic> parsedData;
  final Map<String, dynamic>? analysisResult;

  ResumeModel({
    required this.id,
    required this.fileName,
    required this.filePath,
    required this.uploadedAt,
    required this.parsedData,
    this.analysisResult,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fileName': fileName,
      'filePath': filePath,
      'uploadedAt': uploadedAt.toIso8601String(),
      'parsedData': parsedData,
      'analysisResult': analysisResult,
    };
  }

  static ResumeModel fromJson(Map<String, dynamic> json) {
    return ResumeModel(
      id: json['id'],
      fileName: json['fileName'],
      filePath: json['filePath'],
      uploadedAt: DateTime.parse(json['uploadedAt']),
      parsedData: json['parsedData'],
      analysisResult: json['analysisResult'],
    );
  }
}

class ResumeSection {
  final String name;
  final String content;
  final double confidence;

  ResumeSection({
    required this.name,
    required this.content,
    this.confidence = 1.0,
  });
}

class ContactInfo {
  final String? email;
  final String? phone;
  final String? linkedin;
  final String? github;
  final String? portfolio;

  ContactInfo({
    this.email,
    this.phone,
    this.linkedin,
    this.github,
    this.portfolio,
  });
}