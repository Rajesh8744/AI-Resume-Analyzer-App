import 'dart:convert';
import 'package:http/http.dart' as http;

class AIAnalyzer {
  // For a 100% free solution, we'll use local analysis
  // You can replace this with a free API like HuggingFace or OpenAI later
  
  static Future<Map<String, dynamic>> analyzeResume(
      Map<String, dynamic> resumeData) async {
    try {
      // Try online analysis first (if you add an API key later)
      return await _analyzeWithLocalAI(resumeData);
    } catch (e) {
      // Fallback to basic analysis
      return _analyzeLocally(resumeData);
    }
  }

  static Future<Map<String, dynamic>> _analyzeWithLocalAI(
      Map<String, dynamic> resumeData) async {
    // This is where you'd integrate a free AI API
    // Example using HuggingFace (free tier available)
    
    final text = (resumeData['text'] as String).substring(0, 1500);
    final skills = resumeData['skills'] as List<String>;
    final sections = resumeData['sections'] as List<String>;
    
    // Calculate scores
    final atsScore = _calculateATSScore(text, sections, skills);
    final contentScore = _calculateContentScore(text, sections);
    final keywordScore = _calculateKeywordScore(text);
    final overallScore = (atsScore + contentScore + keywordScore) / 3;
    
    // Generate feedback
    final strengths = _identifyStrengths(text, sections, skills);
    final improvements = _identifyImprovements(text, sections, skills);
    final suggestions = _generateSuggestions(text, skills);
    
    return {
      'overallScore': overallScore,
      'atsScore': atsScore,
      'contentScore': contentScore,
      'keywordScore': keywordScore,
      'strengths': strengths,
      'improvements': improvements,
      'suggestions': suggestions,
      'missingKeywords': _findMissingKeywords(text),
      'analyzedAt': DateTime.now().toIso8601String(),
    };
  }

  static Map<String, dynamic> _analyzeLocally(Map<String, dynamic> resumeData) {
    // Basic analysis without any external API
    final text = resumeData['text'] as String;
    final sections = resumeData['sections'] as List<String>;
    final skills = resumeData['skills'] as List<String>;
    
    final atsScore = _calculateATSScore(text, sections, skills);
    final contentScore = _calculateContentScore(text, sections);
    final keywordScore = _calculateKeywordScore(text);
    final overallScore = (atsScore + contentScore + keywordScore) / 3;
    
    return {
      'overallScore': overallScore.roundToDouble(),
      'atsScore': atsScore.roundToDouble(),
      'contentScore': contentScore.roundToDouble(),
      'keywordScore': keywordScore.roundToDouble(),
      'strengths': _identifyStrengths(text, sections, skills),
      'improvements': _identifyImprovements(text, sections, skills),
      'suggestions': _generateSuggestions(text, skills),
      'missingKeywords': _findMissingKeywords(text),
      'analyzedAt': DateTime.now().toIso8601String(),
      'note': 'Basic local analysis - add AI API for enhanced results',
    };
  }

  static double _calculateATSScore(String text, List<String> sections, List<String> skills) {
    double score = 50.0;
    
    // Positive factors
    if (text.length > 200) score += 10;
    if (sections.contains('experience')) score += 10;
    if (sections.contains('education')) score += 10;
    if (sections.contains('skills')) score += 10;
    if (skills.length >= 5) score += 10;
    if (text.contains(RegExp(r'\d+%|\$\d+'))) score += 5; // Quantified achievements
    
    // Negative factors
    if (text.toLowerCase().contains('references available')) score -= 5;
    if (text.length > 2000) score -= 5; // Too long
    
    return score.clamp(0, 100).toDouble();
  }

  static double _calculateContentScore(String text, List<String> sections) {
    double score = 50.0;
    
    // Check for essential sections
    final essentialSections = ['experience', 'education', 'skills'];
    final presentSections = essentialSections.where((section) => 
        sections.contains(section)).length;
    
    score += (presentSections / essentialSections.length) * 30;
    
    // Check length
    final wordCount = text.split(' ').length;
    if (wordCount >= 200 && wordCount <= 800) {
      score += 10; // Good length
    } else if (wordCount < 100) {
      score -= 10; // Too short
    } else if (wordCount > 1000) {
      score -= 5; // Too long
    }
    
    return score.clamp(0, 100).toDouble();
  }

  static double _calculateKeywordScore(String text) {
    final actionVerbs = [
      'achieved', 'managed', 'developed', 'implemented', 'created',
      'increased', 'decreased', 'improved', 'reduced', 'optimized',
      'led', 'initiated', 'designed', 'built', 'launched', 'established',
      'resolved', 'delivered', 'exceeded', 'transformed'
    ];
    
    final industryKeywords = [
      'agile', 'scrum', 'ci/cd', 'devops', 'cloud', 'api', 'rest',
      'microservices', 'full stack', 'frontend', 'backend', 'mobile',
      'responsive', 'ux/ui', 'database', 'security', 'testing', 'qa'
    ];
    
    int actionVerbCount = 0;
    int industryKeywordCount = 0;
    final lowerText = text.toLowerCase();
    
    for (final verb in actionVerbs) {
      if (lowerText.contains(verb)) actionVerbCount++;
    }
    
    for (final keyword in industryKeywords) {
      if (lowerText.contains(keyword)) industryKeywordCount++;
    }
    
    final actionVerbScore = (actionVerbCount / actionVerbs.length * 50).clamp(0, 50);
    final industryKeywordScore = (industryKeywordCount / industryKeywords.length * 50).clamp(0, 50);
    
    return (actionVerbScore + industryKeywordScore).toDouble();
  }

  static List<String> _identifyStrengths(String text, List<String> sections, List<String> skills) {
    final strengths = <String>[];
    
    if (sections.contains('experience')) {
      strengths.add('Clear work experience section');
    }
    if (sections.contains('education')) {
      strengths.add('Education background provided');
    }
    if (skills.length >= 5) {
      strengths.add('Good number of technical skills');
    }
    if (text.contains(RegExp(r'\d+%'))) {
      strengths.add('Quantifiable achievements present');
    }
    if (sections.contains('projects')) {
      strengths.add('Project portfolio included');
    }
    if (text.split(' ').length >= 200) {
      strengths.add('Sufficient content depth');
    }
    
    return strengths.isNotEmpty ? strengths : ['Well-structured resume format'];
  }

  static List<String> _identifyImprovements(String text, List<String> sections, List<String> skills) {
    final improvements = <String>[];
    
    if (!sections.contains('summary')) {
      improvements.add('Add a professional summary at the top');
    }
    if (skills.isEmpty) {
      improvements.add('Add a dedicated skills section');
    }
    if (skills.length < 5) {
      improvements.add('Include more specific technical skills');
    }
    if (!text.contains(RegExp(r'\d+%|\$\d+'))) {
      improvements.add('Quantify achievements with numbers and percentages');
    }
    
    // Check for action verbs
    final actionVerbs = ['managed', 'led', 'created', 'developed', 'increased'];
    final hasActionVerbs = actionVerbs.any((verb) => text.toLowerCase().contains(verb));
    if (!hasActionVerbs) {
      improvements.add('Use more action verbs to start bullet points');
    }
    
    improvements.add('Tailor keywords to specific job descriptions');
    improvements.add('Ensure consistent formatting and spacing');
    
    return improvements;
  }

  static List<String> _generateSuggestions(String text, List<String> skills) {
    final suggestions = [
      'Keep resume to 1-2 pages maximum',
      'Use bullet points for readability',
      'Quantify achievements with numbers (e.g., "increased sales by 30%")',
      'Include relevant keywords from job description',
      'Proofread for spelling and grammar errors',
      'Save as PDF for consistent formatting',
      'Use a clean, professional font (Arial, Calibri, Times New Roman)',
      'Include both technical and soft skills',
      'Add links to portfolio, GitHub, or LinkedIn',
      'Customize resume for each job application',
    ];
    
    // Add skill-specific suggestions
    if (skills.contains('flutter') || skills.contains('dart')) {
      suggestions.add('Consider adding Flutter/Dart specific projects to portfolio');
    }
    
    if (skills.contains('aws') || skills.contains('azure')) {
      suggestions.add('Highlight cloud certifications and projects');
    }
    
    return suggestions;
  }

  static List<String> _findMissingKeywords(String text) {
    final commonKeywords = [
      'problem solving', 'teamwork', 'communication', 'leadership',
      'project management', 'agile', 'scrum', 'collaboration'
    ];
    
    final missing = <String>[];
    final lowerText = text.toLowerCase();
    
    for (final keyword in commonKeywords) {
      if (!lowerText.contains(keyword)) {
        missing.add(keyword);
      }
    }
    
    return missing.take(5).toList(); // Return top 5 missing keywords
  }
}