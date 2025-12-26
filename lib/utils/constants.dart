import 'dart:ui';

class AppColors {
  static const Color primary = Color(0xFF4361EE);
  static const Color secondary = Color(0xFF3A0CA3);
  static const Color accent = Color(0xFF7209B7);
  static const Color success = Color(0xFF4CC9F0);
  static const Color warning = Color(0xFFF72585);
  static const Color lightText = Color(0xFF6C757D);
  static const Color darkText = Color(0xFF212529);
  static const Color background = Color(0xFFF8F9FA);
  static const Color cardBackground = Color(0xFFFFFFFF);
}

class AppStrings {
  static const String appName = 'AI Resume Analyzer';
  static const String appTagline = 'Improve your resume with AI-powered feedback';
  static const String uploadInstructions = 'Upload your resume in TXT, DOC, or DOCX format';
  static const String analyzingMessage = 'Analyzing your resume with AI...';
  static const String analysisComplete = 'Analysis complete!';
}

class AppDimensions {
  static const double defaultPadding = 16.0;
  static const double cardRadius = 12.0;
  static const double buttonHeight = 56.0;
  static const double iconSize = 24.0;
}

class ApiEndpoints {
  // Add your free AI API endpoints here when ready
  static const String huggingFace = 'https://api-inference.huggingface.co/models/';
  static const String openAI = 'https://api.openai.com/v1/chat/completions';
}