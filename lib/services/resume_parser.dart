import 'dart:io';
import 'dart:convert';
import 'package:ai_resume_analyzer/utils/helpers.dart';

class ResumeParser {
  static Future<Map<String, dynamic>> parseFile(File file) async {
    try {
      final path = file.path;
      final extension = path.split('.').last.toLowerCase();
      
      String text;
      
      switch (extension) {
        case 'txt':
          text = await file.readAsString();
          break;
        case 'doc':
        case 'docx':
          text = await _parseWordFile(file);
          break;
        default:
          // Try to read as text for other formats
          text = utf8.decode(await file.readAsBytes(), allowMalformed: true);
      }
      
      return _extractResumeData(text);
    } catch (e) {
      // Fallback: Return basic data with error message
      return {
        'text': 'Error parsing file: $e',
        'wordCount': 0,
        'lineCount': 0,
        'sections': [],
        'contactInfo': {},
        'education': [],
        'experience': [],
        'skills': [],
        'error': e.toString(),
      };
    }
  }

  static Future<String> _parseWordFile(File file) async {
    // Basic Word file parsing - in production, use a proper library
    final bytes = await file.readAsBytes();
    final text = utf8.decode(bytes, allowMalformed: true);
    
    // Try to extract readable text
    final cleanText = text.replaceAll(RegExp(r'[^\x20-\x7E\n\r\t]'), ' ');
    return cleanText.trim();
  }

  static Map<String, dynamic> _extractResumeData(String text) {
    final lines = text.split('\n');
    final cleanedText = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    
    return {
      'text': cleanedText,
      'wordCount': cleanedText.split(' ').length,
      'lineCount': lines.length,
      'sections': _extractSections(cleanedText),
      'contactInfo': _extractContactInfo(cleanedText),
      'education': _extractEducation(cleanedText),
      'experience': _extractExperience(cleanedText),
      'skills': _extractSkills(cleanedText),
      'achievements': _extractAchievements(cleanedText),
      'certifications': _extractCertifications(cleanedText),
    };
  }

  static List<String> _extractSections(String text) {
    final sections = <String>[];
    final sectionKeywords = {
      'experience': ['experience', 'work', 'employment', 'professional'],
      'education': ['education', 'academic', 'university', 'college', 'degree'],
      'skills': ['skills', 'technical', 'competencies', 'abilities'],
      'summary': ['summary', 'objective', 'profile'],
      'projects': ['projects', 'portfolio'],
      'certifications': ['certifications', 'certificates', 'licenses'],
      'achievements': ['achievements', 'awards', 'honors'],
    };
    
    for (final entry in sectionKeywords.entries) {
      for (final keyword in entry.value) {
        if (text.toLowerCase().contains(keyword)) {
          sections.add(entry.key);
          break;
        }
      }
    }
    
    return sections;
  }

  static Map<String, String> _extractContactInfo(String text) {
    final emailRegExp = RegExp(r'[\w\.-]+@[\w\.-]+\.\w+');
    final phoneRegExp = RegExp(r'\(?\d{3}\)?[-.\s]?\d{3}[-.\s]?\d{4}');
    final linkedInRegExp = RegExp(r'linkedin\.com/in/[\w\-]+');
    final githubRegExp = RegExp(r'github\.com/[\w\-]+');
    
    return {
      'email': emailRegExp.firstMatch(text)?.group(0) ?? '',
      'phone': phoneRegExp.firstMatch(text)?.group(0) ?? '',
      'linkedin': linkedInRegExp.firstMatch(text)?.group(0) ?? '',
      'github': githubRegExp.firstMatch(text)?.group(0) ?? '',
    };
  }

  static List<String> _extractEducation(String text) {
    final lines = text.split('\n');
    final educationLines = <String>[];
    
    for (final line in lines) {
      if (line.length > 10) {
        final lowerLine = line.toLowerCase();
        if (lowerLine.contains('university') ||
            lowerLine.contains('college') ||
            lowerLine.contains('bachelor') ||
            lowerLine.contains('master') ||
            lowerLine.contains('phd') ||
            lowerLine.contains('degree') ||
            lowerLine.contains('diploma') ||
            lowerLine.contains('school')) {
          educationLines.add(line.trim());
        }
      }
    }
    
    return educationLines.take(5).toList(); // Limit to 5 most relevant
  }

  static List<String> _extractExperience(String text) {
    final lines = text.split('\n');
    final experienceLines = <String>[];
    
    for (final line in lines) {
      if (line.length > 15) {
        final lowerLine = line.toLowerCase();
        if ((lowerLine.contains('experience') ||
                lowerLine.contains('worked') ||
                lowerLine.contains('employed') ||
                lowerLine.contains('position') ||
                lowerLine.contains('role') ||
                lowerLine.contains('job')) &&
            !lowerLine.contains('no experience')) {
          experienceLines.add(line.trim());
        }
      }
    }
    
    return experienceLines.take(10).toList(); // Limit to 10 most relevant
  }

  static List<String> _extractSkills(String text) {
    final commonSkills = [
      'python', 'java', 'javascript', 'typescript', 'react', 'angular', 'vue',
      'flutter', 'dart', 'node.js', 'express', 'spring', 'django', 'flask',
      'aws', 'azure', 'gcp', 'docker', 'kubernetes', 'terraform', 'ansible',
      'sql', 'mysql', 'postgresql', 'mongodb', 'redis', 'firebase', 'supabase',
      'machine learning', 'ai', 'data science', 'tensorflow', 'pytorch',
      'git', 'github', 'gitlab', 'ci/cd', 'jenkins', 'agile', 'scrum',
      'leadership', 'communication', 'problem solving', 'teamwork', 'project management',
    ];
    
    final foundSkills = <String>{};
    final lowerText = text.toLowerCase();
    
    for (final skill in commonSkills) {
      if (lowerText.contains(skill)) {
        foundSkills.add(skill);
      }
    }
    
    // Also extract skills mentioned in bullet points
    final bulletPoints = text.split(RegExp(r'[•\-*]'));
    for (final point in bulletPoints) {
      for (final skill in commonSkills) {
        if (point.toLowerCase().contains(skill)) {
          foundSkills.add(skill);
        }
      }
    }
    
    return foundSkills.toList();
  }

  static List<String> _extractAchievements(String text) {
    final lines = text.split('\n');
    final achievements = <String>[];
    
    for (final line in lines) {
      if (line.length > 20) {
        // Look for quantifiable achievements
        if (RegExp(r'\d+%|\$\d+|\d+\s*%|\d+\s*times|\d+\s*people').hasMatch(line) ||
            line.toLowerCase().contains('achieved') ||
            line.toLowerCase().contains('increased') ||
            line.toLowerCase().contains('decreased') ||
            line.toLowerCase().contains('improved') ||
            line.toLowerCase().contains('reduced')) {
          achievements.add(line.trim());
        }
      }
    }
    
    return achievements.take(5).toList();
  }

  static List<String> _extractCertifications(String text) {
    final lines = text.split('\n');
    final certifications = <String>[];
    final certKeywords = ['certified', 'certification', 'aws', 'azure', 'google', 'pmp', 'scrum'];
    
    for (final line in lines) {
      final lowerLine = line.toLowerCase();
      for (final keyword in certKeywords) {
        if (lowerLine.contains(keyword)) {
          certifications.add(line.trim());
          break;
        }
      }
    }
    
    return certifications;
  }
}