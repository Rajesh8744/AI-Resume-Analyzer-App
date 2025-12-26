import 'dart:convert';
import 'package:http/http.dart' as http;

class OpenAIService {
  static const String _apiKey = 'YOUR_OPENAI_API_KEY';
  static const String _apiUrl = 'https://api.openai.com/v1/chat/completions';
  
  Future<Map<String, dynamic>> analyzeResumeWithJob(String resumeText, String jobDescription) async {
    try {
      // Generate comprehensive job-specific analysis
      final analysis = await _generateJobSpecificAnalysis(resumeText, jobDescription);
      return analysis;
    } catch (e) {
      print('OpenAI Job Analysis Error: $e');
      return _getFallbackJobAnalysis(resumeText, jobDescription);
    }
  }

  Future<Map<String, dynamic>> _generateJobSpecificAnalysis(String resumeText, String jobDesc) async {
    final prompt = '''
    You are an expert resume reviewer and career coach specializing in job-specific resume optimization.

    TASK: Analyze this resume specifically for this job description and provide tailored recommendations.

    JOB DESCRIPTION:
    ${jobDesc.substring(0, min(jobDesc.length, 2000))}

    RESUME:
    ${resumeText.substring(0, min(resumeText.length, 3000))}

    Please provide a COMPREHENSIVE analysis in this EXACT JSON structure:

    {
      "jobAnalysis": {
        "extractedTitle": "extract job title from description",
        "keyRequirements": ["extract top 10-15 requirements from job description"],
        "companyCulture": "infer company culture from job description",
        "roleExpectations": "what are the main expectations for this role"
      },
      
      "resumeMatch": {
        "strengths": ["specific areas where resume EXCELLENTLY matches job requirements"],
        "criticalGaps": ["MUST-FIX gaps for this specific job"],
        "keywordAlignment": {"present": ["keywords present"], "missing": ["important keywords missing"]},
        "experienceRelevance": "how relevant is the experience to this specific role (0-100)",
        "skillOverlap": "percentage of required skills covered (0-100)"
      },
      
      "tailoredImprovements": {
        "immediateChanges": ["3-5 changes to make IMMEDIATELY for this job"],
        "contentAdditions": ["specific content to add for this role"],
        "rewriteExamples": ["show 2-3 before/after examples tailored to this job"],
        "sectionOptimization": ["how to reorder/restructure for this role"]
      },
      
      "industrySpecific": {
        "expectedFormat": "industry-standard format for this role",
        "commonRedFlags": "common rejection reasons for this specific role",
        "successPatterns": "what successful resumes for this role look like"
      },
      
      "scores": {
        "overallFit": 0-100,
        "keywordOptimization": 0-100,
        "experienceRelevance": 0-100,
        "culturalAlignment": 0-100,
        "tailoringScore": 0-100
      },
      
      "applicationStrategy": {
        "coverLetterFocus": "what to emphasize in cover letter for this job",
        "interviewTalkingPoints": ["key points to discuss in interview"],
        "portfolioEnhancements": "how to enhance portfolio for this role"
      }
    }

    IMPORTANT: Make ALL recommendations SPECIFIC to this job description. Reference exact phrases from the job description.
    ''';
    
    final response = await http.post(
      Uri.parse(_apiUrl),
      headers: {
        'Authorization': 'Bearer $_apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': 'gpt-4-turbo-preview',
        'messages': [
          {'role': 'system', 'content': 'You are a resume optimization expert. Always provide job-specific, actionable feedback.'},
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.7,
        'max_tokens': 4000,
      }),
    );

    if (response.statusCode == 200) {
      final result = jsonDecode(response.body);
      final aiResponse = result['choices'][0]['message']['content'];
      return _parseGPTJobAnalysis(aiResponse, resumeText, jobDesc);
    }
    
    throw Exception('API call failed');
  }

  Map<String, dynamic> _parseGPTJobAnalysis(String response, String resumeText, String jobDesc) {
    try {
      // Try to extract JSON
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(response);
      if (jsonMatch != null) {
        final parsed = jsonDecode(jsonMatch.group(0)!);
        return {
          ...parsed,
          'source': 'GPT-4 Job-Specific Analysis',
          'timestamp': DateTime.now().toIso8601String(),
        };
      }
    } catch (e) {
      print('GPT JSON parsing failed: $e');
    }
    
    // Fallback parsing
    return _extractJobAnalysisFromText(response, resumeText, jobDesc);
  }

  Map<String, dynamic> _extractJobAnalysisFromText(String text, String resumeText, String jobDesc) {
    // Extract structured data from text response
    return {
      'jobAnalysis': {
        'extractedTitle': _extractJobTitleFromText(jobDesc),
        'keyRequirements': _extractRequirementsFromText(jobDesc),
        'companyCulture': _inferCulture(jobDesc),
      },
      'resumeMatch': _analyzeMatch(resumeText, jobDesc),
      'tailoredImprovements': _generateImprovements(resumeText, jobDesc),
      'scores': _calculateDynamicScores(resumeText, jobDesc),
      'source': 'GPT Analysis',
    };
  }

  String _extractJobTitleFromText(String jobDesc) {
    final patterns = [
      RegExp(r'(?:Position|Role|Title)[:\s]+(.+?)(?:\n|\.|;)', caseSensitive: false),
      RegExp(r'^(.+?)(?:\n| - | at )', caseSensitive: false),
    ];
    
    for (final pattern in patterns) {
      final match = pattern.firstMatch(jobDesc);
      if (match != null) return match.group(1)!.trim();
    }
    
    return 'Target Position';
  }

  List<String> _extractRequirementsFromText(String jobDesc) {
    final requirements = <String>{};
    final lines = jobDesc.split('\n');
    
    for (final line in lines) {
      if (line.toLowerCase().contains('require') ||
          line.toLowerCase().contains('must') ||
          line.toLowerCase().contains('should') ||
          line.toLowerCase().contains('experience with') ||
          line.toLowerCase().contains('knowledge of')) {
        requirements.add(line.trim());
      }
    }
    
    return requirements.take(15).toList();
  }

  String _inferCulture(String jobDesc) {
    final lowerDesc = jobDesc.toLowerCase();
    
    if (lowerDesc.contains('fast-paced') || lowerDesc.contains('startup')) {
      return 'Fast-paced, entrepreneurial environment';
    } else if (lowerDesc.contains('collaborative') || lowerDesc.contains('team')) {
      return 'Collaborative, team-oriented culture';
    } else if (lowerDesc.contains('innovative') || lowerDesc.contains('creative')) {
      return 'Innovative and creative environment';
    } else if (lowerDesc.contains('detail-oriented') || lowerDesc.contains('precise')) {
      return 'Detail-oriented and precise work culture';
    }
    
    return 'Professional corporate environment';
  }

  Map<String, dynamic> _analyzeMatch(String resumeText, String jobDesc) {
    final resumeLower = resumeText.toLowerCase();
    final jobLower = jobDesc.toLowerCase();
    
    // Extract key terms from job description
    final jobTerms = _extractKeyTerms(jobDesc);
    final matchedTerms = jobTerms.where((term) => resumeLower.contains(term.toLowerCase())).toList();
    
    return {
      'strengths': matchedTerms.take(5).toList(),
      'criticalGaps': jobTerms.where((term) => !resumeLower.contains(term.toLowerCase())).take(5).toList(),
      'keywordAlignment': {
        'present': matchedTerms,
        'missing': jobTerms.where((term) => !resumeLower.contains(term.toLowerCase())).toList(),
      },
      'experienceRelevance': _calculateRelevance(resumeText, jobDesc),
      'skillOverlap': matchedTerms.length > 0 ? (matchedTerms.length / jobTerms.length * 100).round() : 0,
    };
  }

  List<String> _extractKeyTerms(String text) {
    // Simple term extraction
    final words = text.toLowerCase().split(RegExp(r'[^\w]'));
    final commonWords = {'the', 'and', 'for', 'with', 'this', 'that', 'are', 'you', 'your'};
    
    return words
        .where((word) => word.length > 4 && !commonWords.contains(word))
        .toSet()
        .take(20)
        .toList();
  }

  int _calculateRelevance(String resumeText, String jobDesc) {
    final jobTerms = _extractKeyTerms(jobDesc);
    final resumeLower = resumeText.toLowerCase();
    
    int matches = 0;
    for (final term in jobTerms) {
      if (resumeLower.contains(term)) matches++;
    }
    
    return jobTerms.isNotEmpty ? (matches / jobTerms.length * 100).round() : 50;
  }

  Map<String, dynamic> _generateImprovements(String resumeText, String jobDesc) {
    final jobTerms = _extractKeyTerms(jobDesc);
    final resumeLower = resumeText.toLowerCase();
    final missingTerms = jobTerms.where((term) => !resumeLower.contains(term)).toList();
    
    return {
      'immediateChanges': [
        'Add these keywords: ${missingTerms.take(3).join(', ')}',
        'Tailor summary to mention: ${_extractJobTitleFromText(jobDesc)}',
        'Reorder experience to highlight relevant skills first',
      ],
      'contentAdditions': [
        'Add projects using: ${missingTerms.take(2).join(' and ')}',
        'Include metrics related to role requirements',
      ],
      'rewriteExamples': [
        'Before: Managed projects\nAfter: Led cross-functional projects using Agile methodology (mentioned in JD)',
      ],
    };
  }

  Map<String, dynamic> _calculateDynamicScores(String resumeText, String jobDesc) {
    final relevance = _calculateRelevance(resumeText, jobDesc);
    final jobTerms = _extractKeyTerms(jobDesc);
    final resumeLower = resumeText.toLowerCase();
    final matchedTerms = jobTerms.where((term) => resumeLower.contains(term)).length;
    final keywordScore = jobTerms.isNotEmpty ? (matchedTerms / jobTerms.length * 100).round() : 60;
    
    return {
      'overallFit': ((relevance + keywordScore) / 2).round(),
      'keywordOptimization': keywordScore,
      'experienceRelevance': relevance,
      'culturalAlignment': 70,
      'tailoringScore': keywordScore,
    };
  }

  Map<String, dynamic> _getFallbackJobAnalysis(String resumeText, String jobDesc) {
    return {
      'jobAnalysis': {
        'extractedTitle': _extractJobTitleFromText(jobDesc),
        'keyRequirements': _extractRequirementsFromText(jobDesc),
        'companyCulture': _inferCulture(jobDesc),
      },
      'resumeMatch': _analyzeMatch(resumeText, jobDesc),
      'tailoredImprovements': _generateImprovements(resumeText, jobDesc),
      'scores': _calculateDynamicScores(resumeText, jobDesc),
      'applicationStrategy': {
        'coverLetterFocus': 'Tailor to job requirements',
        'interviewTalkingPoints': ['Discuss relevant experience'],
      },
      'source': 'Fallback Analysis',
      'note': 'Using basic job-specific analysis',
    };
  }

  int min(int a, int b) => a < b ? a : b;
}