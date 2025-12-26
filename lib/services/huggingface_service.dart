import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class HuggingFaceService {
  // Better models for accurate resume analysis
  static const String _apiKey = ''; // Your HuggingFace token
  
  // Models that work well for structured analysis
  static const Map<String, String> _models = {
    'mistral': 'https://api-inference.huggingface.co/models/mistralai/Mistral-7B-Instruct-v0.2',
    'llama2': 'https://api-inference.huggingface.co/models/meta-llama/Llama-2-7b-chat-hf',
    'zephyr': 'https://api-inference.huggingface.co/models/HuggingFaceH4/zephyr-7b-beta',
    'falcon': 'https://api-inference.huggingface.co/models/tiiuae/falcon-7b-instruct',
  };
  
  // Cache
  static final Map<String, Map<String, dynamic>> _cache = {};

  Future<Map<String, dynamic>> analyzeResumeWithJob(String resumeText, String jobDescription) async {
    try {
      final cacheKey = '${resumeText.hashCode}_${jobDescription.hashCode}';
      
      if (_cache.containsKey(cacheKey)) {
        return _cache[cacheKey]!;
      }

      // Try multiple models for best results
      Map<String, dynamic>? analysis;
      
      for (final model in _models.entries) {
        try {
          analysis = await _analyzeWithModel(resumeText, jobDescription, model.value, model.key);
          if (analysis != null && analysis.isNotEmpty) {
            break;
          }
        } catch (e) {
          print('Model ${model.key} failed: $e');
          continue;
        }
      }
      
      if (analysis == null) {
        analysis = _getDetailedLocalAnalysis(resumeText, jobDescription);
      }
      
      _cache[cacheKey] = analysis!;
      await _saveToCache(cacheKey, analysis);
      
      return analysis;
      
    } catch (e) {
      print('HuggingFace Analysis Error: $e');
      return _getDetailedFallbackAnalysis(resumeText, jobDescription);
    }
  }

  Future<Map<String, dynamic>?> _analyzeWithModel(
    String resumeText, 
    String jobDescription, 
    String modelUrl,
    String modelName
  ) async {
    final prompt = _createDetailedPrompt(resumeText, jobDescription);
    
    final response = await http.post(
      Uri.parse(modelUrl),
      headers: {
        'Authorization': 'Bearer $_apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'inputs': prompt,
        'parameters': {
          'max_new_tokens': 2000,
          'temperature': 0.3, // Lower temperature for more consistent results
          'top_p': 0.95,
          'repetition_penalty': 1.2,
          'do_sample': true,
          'return_full_text': false,
        }
      }),
    );

    if (response.statusCode == 200) {
      final result = jsonDecode(response.body);
      final aiResponse = result[0]?['generated_text'] ?? '';
      
      print('AI Response from $modelName: ${aiResponse.length} chars');
      
      final analysis = _parseDetailedResponse(aiResponse, resumeText, jobDescription);
      analysis['modelUsed'] = modelName;
      
      return analysis;
    }
    
    return null;
  }

  String _createDetailedPrompt(String resumeText, String jobDescription) {
    // Clean and prepare text
    final cleanResume = _cleanText(resumeText.substring(0, min(resumeText.length, 4000)));
    final cleanJobDesc = _cleanText(jobDescription.substring(0, min(jobDescription.length, 2000)));
    
    return '''
    You are an EXPERT resume reviewer and career coach with 10+ years experience at top companies.
    Analyze this resume CRITICALLY for the specific job mentioned.

    JOB DESCRIPTION:
    ${cleanJobDesc.isNotEmpty ? cleanJobDesc : "No specific job description provided. Analyze as a general strong resume."}

    RESUME TO ANALYZE:
    ${cleanResume}

    IMPORTANT: Be VERY SPECIFIC and DETAILED. Reference exact content from the resume.
    Provide CONCRETE, ACTIONABLE feedback.

    Analyze in these EXACT sections:

    ## 1. QUANTITATIVE ANALYSIS
    - Word count, section counts, formatting statistics
    - Action verb count and quality
    - Quantifiable achievements count
    - Skills-to-experience ratio
    - Readability score

    ## 2. CONTENT QUALITY (Be SPECIFIC)
    - List EXACT bullet points that need improvement (copy them from resume)
    - For each weak point, provide IMPROVED version
    - Identify vague statements that need numbers
    - Check for consistent tense and voice
    - Grammar and spelling issues (list them)

    ## 3. ATS (Applicant Tracking System) COMPATIBILITY
    - Specific formatting issues that might break ATS
    - Font and spacing problems
    - File format recommendations
    - Keyword density analysis

    ## 4. JOB-SPECIFIC ANALYSIS (If job description provided)
    - EXACT match percentage with job requirements
    - List MISSING keywords from job description
    - Identify experience gaps for this specific role
    - Suggest ADDITIONS specifically for this job

    ## 5. STRUCTURAL IMPROVEMENTS
    - Suggest EXACT section reordering
    - Recommend specific content to move/remove/add
    - White space optimization
    - Bullet point formatting improvements

    ## 6. ACHIEVEMENT OPTIMIZATION
    - Find achievements that can be quantified (list them)
    - Suggest specific metrics to add
    - STAR method application opportunities

    ## 7. SKILLS ANALYSIS
    - Technical skills vs soft skills balance
    - Missing industry-standard skills
    - Skills hierarchy and organization
    - Certification recommendations

    ## 8. CAREER STRATEGY
    - Next career move suggestions
    - Portfolio/project recommendations
    - Networking strategy for this role
    - Interview preparation tips

    Provide output in this EXACT JSON format:
    {
      "quantitativeAnalysis": {
        "wordCount": number,
        "sectionCount": number,
        "actionVerbs": number,
        "quantifiedAchievements": number,
        "readabilityScore": 0-100,
        "skillsCount": number
      },
      "contentCritique": {
        "weakBulletPoints": [
          {
            "original": "exact text from resume",
            "problem": "specific issue",
            "improvedVersion": "rewritten version"
          }
        ],
        "vagueStatements": ["list exact vague statements"],
        "grammarIssues": ["list specific issues"],
        "tenseInconsistencies": ["list inconsistencies"]
      },
      "atsCompatibility": {
        "score": 0-100,
        "issues": ["specific formatting issues"],
        "recommendations": ["specific fixes"],
        "keywordDensity": "analysis"
      },
      "jobSpecific": {
        "matchScore": 0-100,
        "missingKeywords": ["exact missing keywords"],
        "experienceGaps": ["specific gaps for this job"],
        "tailoredAdditions": ["specific content to add"]
      },
      "structuralChanges": {
        "sectionOrder": ["suggested order"],
        "contentToRemove": ["specific content"],
        "contentToAdd": ["specific content"],
        "formattingFixes": ["specific fixes"]
      },
      "achievementOptimization": {
        "quantifiableOpportunities": [
          {
            "original": "achievement text",
            "suggestedMetrics": "specific numbers to add",
            "improvedVersion": "quantified version"
          }
        ],
        "starMethodApplications": ["where to apply STAR method"]
      },
      "skillsAssessment": {
        "technicalSkills": ["list from resume"],
        "missingSkills": ["industry skills missing"],
        "organizationScore": 0-100,
        "certificationSuggestions": ["specific certs"]
      },
      "careerStrategy": {
        "nextSteps": ["specific actions"],
        "portfolioProjects": ["project ideas"],
        "networkingTargets": ["specific groups/people"],
        "interviewFocus": ["what to emphasize"]
      },
      "overallScores": {
        "content": 0-100,
        "structure": 0-100,
        "ats": 0-100,
        "jobFit": 0-100,
        "achievements": 0-100,
        "skills": 0-100,
        "overall": 0-100
      },
      "criticalActionItems": ["MUST-DO items in priority order"],
      "timeline": {
        "immediate": ["do today"],
        "thisWeek": ["do this week"],
        "thisMonth": ["do this month"]
      }
    }

    IMPORTANT: Be brutally honest. Point out EVERY flaw. Provide SPECIFIC examples from the resume.
    ''';
  }

  Map<String, dynamic> _parseDetailedResponse(String aiResponse, String resumeText, String jobDescription) {
    try {
      // Try to extract JSON
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(aiResponse);
      if (jsonMatch != null) {
        final jsonString = jsonMatch.group(0)!;
        final parsed = jsonDecode(jsonString);
        
        // Validate and enhance the parsed data
        return _validateAndEnhanceAnalysis(parsed, resumeText, jobDescription);
      }
    } catch (e) {
      print('JSON parsing failed: $e');
    }
    
    // Fallback: Extract structured data from text
    return _extractStructuredDataFromText(aiResponse, resumeText, jobDescription);
  }

  Map<String, dynamic> _validateAndEnhanceAnalysis(
    Map<String, dynamic> parsed, 
    String resumeText, 
    String jobDescription
  ) {
    // Ensure all required fields exist
    final enhanced = Map<String, dynamic>.from(parsed);
    
    // Calculate additional metrics
    enhanced['calculatedMetrics'] = _calculateDetailedMetrics(resumeText, jobDescription);
    
    // Add timestamp
    enhanced['analyzedAt'] = DateTime.now().toIso8601String();
    
    // Add confidence score
    enhanced['confidenceScore'] = _calculateConfidenceScore(enhanced);
    
    return enhanced;
  }

  Map<String, dynamic> _extractStructuredDataFromText(String text, String resumeText, String jobDescription) {
    // Extract sections from unstructured text
    final sections = {
      'Content Issues': _extractSection(text, 'CONTENT QUALITY', 'ATS COMPATIBILITY'),
      'Structural Issues': _extractSection(text, 'STRUCTURAL', 'ACHIEVEMENT'),
      'Job Specific': _extractSection(text, 'JOB-SPECIFIC', 'SKILLS'),
      'Recommendations': _extractSection(text, 'RECOMMENDATIONS', 'CONCLUSION'),
    };
    
    // Parse bullet points
    final bulletPattern = RegExp(r'[-•*]\s*(.+?)(?=\n[-•*]|\n\n|\n[A-Z]|\$)');
    final bullets = bulletPattern.allMatches(text).map((m) => m.group(1)!.trim()).toList();
    
    // Parse scores mentioned
    final scorePattern = RegExp(r'(\d{1,3})%|score.*?(\d{1,3})');
    final scores = scorePattern.allMatches(text).map((m) {
      final score = int.tryParse(m.group(1) ?? m.group(2) ?? '0') ?? 0;
      return score;
    }).toList();
    
    final avgScore = scores.isNotEmpty ? scores.reduce((a, b) => a + b) ~/ scores.length : 60;
    
    return {
      'extractedSections': sections,
      'keyPoints': bullets.take(20).toList(),
      'scores': {
        'overall': avgScore,
        'content': avgScore - 5,
        'structure': avgScore - 10,
        'ats': avgScore - 15,
      },
      'criticalIssues': _extractCriticalIssues(text),
      'specificSuggestions': _extractSpecificSuggestions(text, resumeText),
      'parsedFromText': true,
      'analyzedAt': DateTime.now().toIso8601String(),
    };
  }

  List<String> _extractSection(String text, String start, String end) {
    final pattern = RegExp('$start[\\s\\S]*?(?=$end|\\n\\n[A-Z]{2,}|\\\$)');
    final match = pattern.firstMatch(text.toUpperCase());
    if (match != null) {
      return match.group(0)!
          .split('\n')
          .where((line) => line.trim().isNotEmpty)
          .skip(1)
          .take(10)
          .toList();
    }
    return [];
  }

  List<String> _extractCriticalIssues(String text) {
    final issuePattern = RegExp(r'(?:issue|problem|weakness|gap|missing):?\s*(.+?)(?=\n|\.|;)', caseSensitive: false);
    return issuePattern.allMatches(text.toLowerCase())
        .map((m) => m.group(1)!.trim())
        .where((issue) => issue.length > 10)
        .take(10)
        .toList();
  }

  List<String> _extractSpecificSuggestions(String text, String resumeText) {
    final suggestions = <String>[];
    final lines = text.split('\n');
    
    for (final line in lines) {
      if ((line.toLowerCase().contains('suggest') || 
           line.toLowerCase().contains('recommend') || 
           line.toLowerCase().contains('add') ||
           line.toLowerCase().contains('change')) &&
          line.length > 20) {
        
        // Check if suggestion references resume content
        final hasReference = resumeText.split(' ').any((word) => 
            word.length > 4 && line.toLowerCase().contains(word.toLowerCase()));
        
        if (hasReference || line.contains('"') || line.contains("'")) {
          suggestions.add(line.trim());
        }
      }
    }
    
    return suggestions.take(15).toList();
  }

  Map<String, dynamic> _calculateDetailedMetrics(String resumeText, String jobDescription) {
    final words = resumeText.split(RegExp(r'\s+'));
    final lines = resumeText.split('\n');
    
    // Count action verbs
    final actionVerbs = ['achieved', 'managed', 'developed', 'increased', 'reduced', 
                        'improved', 'created', 'led', 'implemented', 'designed'];
    int verbCount = 0;
    for (final verb in actionVerbs) {
      final matches = RegExp(r'\b' + verb + r'\b', caseSensitive: false).allMatches(resumeText);
      verbCount += matches.length;
    }
    
    // Count quantifiable achievements
    final numberPattern = RegExp(r'\d+%|\$\d+|\d+\s*(?:years|months|people|clients|projects)');
    final quantified = numberPattern.allMatches(resumeText).length;
    
    // Count sections
    final sectionKeywords = ['experience', 'education', 'skills', 'projects', 'certifications'];
    int sectionCount = 0;
    for (final section in sectionKeywords) {
      if (resumeText.toLowerCase().contains(section)) sectionCount++;
    }
    
    // Calculate readability (simple Flesch-like)
    final wordCount = words.length;
    final sentenceCount = resumeText.split(RegExp(r'[.!?]')).length;
    final avgSentenceLength = wordCount / max(sentenceCount, 1);
    final readabilityScore = (100 - min((avgSentenceLength * 3) as int, 100)).toInt();
    
    // Skills analysis
    final skills = _extractSkills(resumeText);
    
    // Job match calculation
    double jobMatchScore = 0;
    if (jobDescription.isNotEmpty) {
      final jobKeywords = _extractKeywords(jobDescription);
      final resumeKeywords = _extractKeywords(resumeText);
      final matches = jobKeywords.where((keyword) => 
          resumeKeywords.any((resumeWord) => 
              resumeWord.toLowerCase().contains(keyword.toLowerCase()) ||
              keyword.toLowerCase().contains(resumeWord.toLowerCase())));
      
      jobMatchScore = jobKeywords.isNotEmpty ? (matches.length / jobKeywords.length * 100) : 0;
    }
    
    return {
      'wordCount': wordCount,
      'lineCount': lines.length,
      'actionVerbs': verbCount,
      'quantifiedAchievements': quantified,
      'sectionCount': sectionCount,
      'readabilityScore': readabilityScore,
      'skillsCount': skills.length,
      'jobMatchScore': jobMatchScore,
      'avgWordLength': _calculateAverageWordLength(words),
      'bulletPointCount': resumeText.split('•').length - 1 + resumeText.split('-').length - 1,
    };
  }

  List<String> _extractSkills(String text) {
    final commonSkills = [
      'python', 'java', 'javascript', 'typescript', 'react', 'angular', 'vue',
      'node.js', 'express', 'django', 'flask', 'spring', 'aws', 'azure', 'gcp',
      'docker', 'kubernetes', 'terraform', 'sql', 'mongodb', 'postgresql',
      'machine learning', 'ai', 'data science', 'tensorflow', 'pytorch',
      'git', 'github', 'agile', 'scrum', 'ci/cd', 'jenkins',
      'leadership', 'communication', 'problem solving', 'teamwork',
    ];
    
    final found = <String>{};
    final lowerText = text.toLowerCase();
    
    for (final skill in commonSkills) {
      if (lowerText.contains(skill)) {
        found.add(skill);
      }
    }
    
    return found.toList();
  }

  List<String> _extractKeywords(String text) {
    final words = text.toLowerCase().split(RegExp(r'[^\w]'));
    final commonWords = {'the', 'and', 'for', 'with', 'this', 'that', 'are', 'you', 'your', 'have', 'from'};
    
    return words
        .where((word) => word.length > 4 && !commonWords.contains(word))
        .toSet()
        .take(50)
        .toList();
  }

  double _calculateAverageWordLength(List<String> words) {
    if (words.isEmpty) return 0;
    final totalLength = words.fold(0, (sum, word) => sum + word.length);
    return totalLength / words.length;
  }

  int _calculateConfidenceScore(Map<String, dynamic> analysis) {
    int score = 50;
    
    // Check for specific data points
    if (analysis['contentCritique'] != null) score += 20;
    if (analysis['quantitativeAnalysis'] != null) score += 15;
    if (analysis['criticalActionItems'] != null) score += 10;
    if (analysis['specificSuggestions'] != null) score += 5;
    
    return min(score, 100);
  }

  Map<String, dynamic> _getDetailedLocalAnalysis(String resumeText, String jobDescription) {
    final metrics = _calculateDetailedMetrics(resumeText, jobDescription);
    final skills = _extractSkills(resumeText);
    
    // Analyze content quality
    final lines = resumeText.split('\n');
    final weakPoints = <String>[];
    final suggestions = <String>[];
    
    for (final line in lines) {
      if (line.length > 20) {
        final lowerLine = line.toLowerCase();
        
        // Identify weak phrases
        final weakPhrases = ['responsible for', 'duties included', 'worked on', 'helped with'];
        for (final phrase in weakPhrases) {
          if (lowerLine.contains(phrase)) {
            weakPoints.add(line.trim());
            suggestions.add('Replace "$phrase" with stronger action verb');
            break;
          }
        }
        
        // Check for quantification
        if (!RegExp(r'\d').hasMatch(line) && 
            (lowerLine.contains('increase') || 
             lowerLine.contains('reduce') || 
             lowerLine.contains('improve'))) {
          suggestions.add('Add numbers to: "${line.substring(0, min(50, line.length))}..."');
        }
      }
    }
    
    return {
      'quantitativeAnalysis': {
        'wordCount': metrics['wordCount'],
        'sectionCount': metrics['sectionCount'],
        'actionVerbs': metrics['actionVerbs'],
        'quantifiedAchievements': metrics['quantifiedAchievements'],
        'readabilityScore': metrics['readabilityScore'],
        'skillsCount': metrics['skillsCount'],
      },
      'contentCritique': {
        'weakBulletPoints': weakPoints.take(5).map((point) => ({
          'original': point,
          'problem': 'Uses weak language or lacks quantification',
          'improvedVersion': _suggestImprovement(point)
        })).toList(),
        'vagueStatements': weakPoints.take(3).toList(),
        'grammarIssues': _checkGrammar(resumeText),
        'tenseInconsistencies': _checkTense(resumeText),
      },
      'atsCompatibility': {
        'score': _calculateATSScore(resumeText),
        'issues': _findATSIssues(resumeText),
        'recommendations': ['Use standard fonts', 'Save as PDF', 'Remove tables/images'],
        'keywordDensity': 'Moderate',
      },
      'jobSpecific': {
        'matchScore': metrics['jobMatchScore'],
        'missingKeywords': _findMissingKeywords(resumeText, jobDescription),
        'experienceGaps': _findExperienceGaps(resumeText, jobDescription),
        'tailoredAdditions': _suggestTailoredAdditions(resumeText, jobDescription),
      },
      'structuralChanges': {
        'sectionOrder': _suggestSectionOrder(resumeText),
        'contentToRemove': weakPoints.take(3).toList(),
        'contentToAdd': _suggestContentToAdd(resumeText, jobDescription),
        'formattingFixes': ['Add more white space', 'Use consistent bullet points'],
      },
      'skillsAssessment': {
        'technicalSkills': skills,
        'missingSkills': _findMissingSkills(resumeText),
        'organizationScore': 70,
        'certificationSuggestions': _suggestCertifications(resumeText),
      },
      'overallScores': {
        'content': max(70, min(90, metrics['readabilityScore'])),
        'structure': 75,
        'ats': _calculateATSScore(resumeText),
        'jobFit': metrics['jobMatchScore'].toInt(),
        'achievements': max(50, min(90, metrics['quantifiedAchievements'] * 10)),
        'skills': max(60, min(90, skills.length * 5)),
        'overall': _calculateOverallScore(metrics),
      },
      'criticalActionItems': [
        'Add numbers to achievements',
        'Use stronger action verbs',
        'Tailor keywords to job description',
        if (jobDescription.isNotEmpty) 'Add specific skills from job description',
      ],
      'timeline': {
        'immediate': ['Fix grammar/spelling issues'],
        'thisWeek': ['Rewrite weak bullet points'],
        'thisMonth': ['Add missing skills/certifications'],
      },
      'calculatedMetrics': metrics,
      'analyzedAt': DateTime.now().toIso8601String(),
      'confidenceScore': 65,
      'source': 'Enhanced Local Analysis',
    };
  }

  // Helper methods for local analysis
  String _suggestImprovement(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('responsible for')) {
      return text.replaceAll(RegExp(r'responsible for', caseSensitive: false), 'Managed');
    } else if (lower.contains('worked on')) {
      return text.replaceAll(RegExp(r'worked on', caseSensitive: false), 'Developed');
    } else if (lower.contains('helped with')) {
      return text.replaceAll(RegExp(r'helped with', caseSensitive: false), 'Contributed to');
    }
    return '$text (Add specific metrics)';
  }

  List<String> _checkGrammar(String text) {
    // Simple grammar checks
    final issues = <String>[];
    final lines = text.split('\n');
    
    for (final line in lines) {
      if (line.contains(' alot ')) issues.add('Use "a lot" instead of "alot"');
      if (line.contains(' its ') && !line.contains("it's")) issues.add('Check "its" vs "it\'s"');
    }
    
    return issues.take(3).toList();
  }

  List<String> _checkTense(String text) {
    final presentTense = RegExp(r'\b(?:am|is|are|do|does)\b', caseSensitive: false);
    final pastTense = RegExp(r'\b(?:was|were|did|had)\b', caseSensitive: false);
    
    final presentCount = presentTense.allMatches(text).length;
    final pastCount = pastTense.allMatches(text).length;
    
    if (presentCount > 0 && pastCount > 0) {
      return ['Mixed verb tenses detected'];
    }
    
    return [];
  }

  int _calculateATSScore(String text) {
    int score = 50;
    
    // Positive factors
    if (text.contains('•') || text.contains('-')) score += 10;
    if (RegExp(r'[\w\.-]+@[\w\.-]+\.\w+').hasMatch(text)) score += 10;
    if (text.contains('Experience') || text.contains('EXPERIENCE')) score += 10;
    if (text.contains('Education') || text.contains('EDUCATION')) score += 10;
    if (text.contains('Skills') || text.contains('SKILLS')) score += 10;
    
    // Negative factors
    if (text.contains('Table') || text.contains('column')) score -= 5;
    if (text.contains('Image') || text.contains('graphic')) score -= 5;
    
    return score.clamp(0, 100);
  }

  List<String> _findATSIssues(String text) {
    final issues = <String>[];
    
    if (text.contains('Table')) issues.add('Avoid tables in resume');
    if (text.contains('Image') || text.contains('.jpg') || text.contains('.png')) {
      issues.add('Remove images/graphics');
    }
    if (text.contains('Columns') || text.contains('multiple columns')) {
      issues.add('Use single column format');
    }
    
    return issues;
  }

  List<String> _findMissingKeywords(String resumeText, String jobDescription) {
    if (jobDescription.isEmpty) return [];
    
    final jobKeywords = _extractKeywords(jobDescription);
    final resumeLower = resumeText.toLowerCase();
    
    return jobKeywords
        .where((keyword) => !resumeLower.contains(keyword.toLowerCase()))
        .take(10)
        .toList();
  }

  List<String> _findExperienceGaps(String resumeText, String jobDescription) {
    if (jobDescription.isEmpty) return [];
    
    final gaps = <String>[];
    final jobLower = jobDescription.toLowerCase();
    
    // Check for common experience requirements
    final requirements = ['years experience', 'experience with', 'knowledge of', 'background in'];
    
    for (final req in requirements) {
      if (jobLower.contains(req)) {
        final match = RegExp(r'\d+\+?\s*' + req).firstMatch(jobLower);
        if (match != null) {
          gaps.add('May need more ${match.group(0)}');
        }
      }
    }
    
    return gaps;
  }

  List<String> _suggestTailoredAdditions(String resumeText, String jobDescription) {
    if (jobDescription.isEmpty) return [];
    
    final suggestions = <String>[];
    final keywords = _findMissingKeywords(resumeText, jobDescription);
    
    if (keywords.isNotEmpty) {
      suggestions.add('Add keywords: ${keywords.take(3).join(', ')}');
    }
    
    // Extract job title
    final titleMatch = RegExp(r'(?:position|role|title)[:\s]+(.+?)(?:\n|\.|;)', caseSensitive: false)
        .firstMatch(jobDescription);
    if (titleMatch != null) {
      suggestions.add('Tailor summary to ${titleMatch.group(1)!.trim()} position');
    }
    
    return suggestions;
  }

  List<String> _suggestSectionOrder(String resumeText) {
    final sections = ['Contact', 'Summary', 'Experience', 'Education', 'Skills', 'Projects'];
    final foundSections = sections.where((section) => 
        resumeText.toLowerCase().contains(section.toLowerCase())).toList();
    
    return foundSections.isNotEmpty ? foundSections : sections;
  }

  List<String> _suggestContentToAdd(String resumeText, String jobDescription) {
    final suggestions = <String>[];
    
    if (!resumeText.toLowerCase().contains('github') && 
        !resumeText.toLowerCase().contains('portfolio')) {
      suggestions.add('Add GitHub/portfolio links');
    }
    
    if (!resumeText.toLowerCase().contains('certification') && 
        !resumeText.toLowerCase().contains('certificate')) {
      suggestions.add('Add certifications section if applicable');
    }
    
    if (jobDescription.isNotEmpty) {
      suggestions.add('Add projects relevant to job description');
    }
    
    return suggestions;
  }

  List<String> _findMissingSkills(String resumeText) {
    final commonMissing = ['docker', 'kubernetes', 'aws', 'agile', 'scrum', 'ci/cd'];
    final resumeLower = resumeText.toLowerCase();
    
    return commonMissing
        .where((skill) => !resumeLower.contains(skill))
        .toList();
  }

  List<String> _suggestCertifications(String resumeText) {
    final suggestions = <String>[];
    final lowerText = resumeText.toLowerCase();
    
    if (lowerText.contains('aws') || lowerText.contains('cloud')) {
      suggestions.add('AWS Certified Solutions Architect');
    }
    if (lowerText.contains('agile') || lowerText.contains('scrum')) {
      suggestions.add('Certified ScrumMaster (CSM)');
    }
    if (lowerText.contains('project') || lowerText.contains('manager')) {
      suggestions.add('Project Management Professional (PMP)');
    }
    
    return suggestions;
  }

  int _calculateOverallScore(Map<String, dynamic> metrics) {
    final scores = [
      metrics['readabilityScore'] ?? 70,
      min(100, (metrics['actionVerbs'] ?? 0) * 5),
      min(100, (metrics['quantifiedAchievements'] ?? 0) * 15),
      min(100, (metrics['sectionCount'] ?? 0) * 15),
      metrics['jobMatchScore']?.toInt() ?? 60,
    ];
    
    final average = scores.reduce((a, b) => a + b) ~/ scores.length;
    return average;
  }

  Map<String, dynamic> _getDetailedFallbackAnalysis(String resumeText, String jobDescription) {
    return _getDetailedLocalAnalysis(resumeText, jobDescription);
  }

  Future<void> _saveToCache(String key, Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('analysis_$key', jsonEncode(data));
      await prefs.setInt('analysis_${key}_time', DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      print('Cache save error: $e');
    }
  }

  String _cleanText(String text) {
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  int min(int a, int b) => a < b ? a : b;
  int max(int a, int b) => a > b ? a : b;
}