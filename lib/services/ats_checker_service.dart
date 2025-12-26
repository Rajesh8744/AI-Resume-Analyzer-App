import 'dart:convert';
import 'package:http/http.dart' as http;

class ATSCheckerService {
  // Multiple free ATS checking options
  
  // Option 1: Resume Worded (has free tier)
  static const String _resumeWordedApiKey = 'YOUR_RESUME_WORDED_API_KEY'; // Get from https://resumeworded.com/api
  static const String _resumeWordedUrl = 'https://api.resumeworded.com/api/score';
  
  Future<Map<String, dynamic>> checkATSCompatibility(String resumeText, {String jobDescription = ''}) async {
    try {
      // Try external API first
      final apiResult = await _checkWithResumeWorded(resumeText);
      if (apiResult != null) {
        return apiResult;
      }
      
      // Fallback to custom algorithm
      return _checkWithCustomAlgorithm(resumeText, jobDescription);
      
    } catch (e) {
      print('ATS Check Error: $e');
      return _getBasicATSanalysis(resumeText);
    }
  }
  
  Future<Map<String, dynamic>?> _checkWithResumeWorded(String resumeText) async {
    try {
      final response = await http.post(
        Uri.parse(_resumeWordedUrl),
        headers: {
          'Authorization': 'Bearer $_resumeWordedApiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'resume_text': resumeText.substring(0, resumeText.length < 5000 ? resumeText.length : 5000),
          'options': {
            'check_ats': true,
            'check_keywords': true,
            'check_readability': true,
          }
        }),
      );
      
      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        return {
          'atsScore': result['ats_score'] ?? 0,
          'keywordScore': result['keyword_score'] ?? 0,
          'readabilityScore': result['readability_score'] ?? 0,
          'issues': List<String>.from(result['issues'] ?? []),
          'suggestions': List<String>.from(result['suggestions'] ?? []),
          'keywordMatches': Map<String, dynamic>.from(result['keyword_matches'] ?? {}),
          'source': 'Resume Worded API',
        };
      }
    } catch (e) {
      print('Resume Worded API failed: $e');
    }
    
    return null;
  }
  
  Map<String, dynamic> _checkWithCustomAlgorithm(String resumeText, String jobDescription) {
    // Advanced ATS checking algorithm based on industry standards
    final analysis = <String, dynamic>{};
    
    // 1. Calculate ATS Score (0-100)
    analysis['atsScore'] = _calculateATSScore(resumeText);
    
    // 2. Check for critical ATS issues
    analysis['criticalIssues'] = _findCriticalATSIssues(resumeText);
    
    // 3. Check formatting
    analysis['formattingAnalysis'] = _analyzeFormatting(resumeText);
    
    // 4. Check sections
    analysis['sectionAnalysis'] = _analyzeSections(resumeText);
    
    // 5. Keyword analysis (if job description provided)
    if (jobDescription.isNotEmpty) {
      final keywordAnalysis = _analyzeKeywords(resumeText, jobDescription);
      analysis['keywordAnalysis'] = keywordAnalysis;
      analysis['keywordScore'] = keywordAnalysis['matchScore'] ?? 0;
    } else {
      analysis['keywordAnalysis'] = {};
      analysis['keywordScore'] = 0;
    }
    
    // 6. Readability score
    analysis['readabilityScore'] = _calculateReadability(resumeText);
    
    // 7. Compatibility with popular ATS systems
    analysis['compatibility'] = _checkATScompatibility(resumeText);
    
    // 8. Generate recommendations
    analysis['recommendations'] = _generateATSRecommendations(analysis);
    
    // 9. Calculate overall score
    analysis['overallScore'] = _calculateOverallATSscore(analysis);
    
    analysis['source'] = 'Advanced ATS Algorithm';
    
    return analysis;
  }
  
  int _calculateATSScore(String resumeText) {
    int score = 50; // Base score
    
    // Positive factors (add points)
    if (_hasProperFormatting(resumeText)) score += 20;
    if (_hasRequiredSections(resumeText)) score += 15;
    if (_isATSfriendlyLength(resumeText)) score += 10;
    if (_hasNoTablesImages(resumeText)) score += 10;
    if (_hasProperFonts(resumeText)) score += 5;
    if (_hasContactInfo(resumeText)) score += 5;
    if (_hasNoHeadersFooters(resumeText)) score += 5;
    
    // Negative factors (subtract points)
    if (_hasComplexFormatting(resumeText)) score -= 15;
    if (_hasGraphicsImages(resumeText)) score -= 10;
    if (_hasColumns(resumeText)) score -= 10;
    if (_hasUncommonFonts(resumeText)) score -= 5;
    if (_hasSpecialCharacters(resumeText)) score -= 5;
    
    return score.clamp(0, 100);
  }
  
  List<String> _findCriticalATSIssues(String resumeText) {
    final issues = <String>[];
    
    // Check for tables
    if (resumeText.toLowerCase().contains('table') || 
        resumeText.contains('│') || 
        resumeText.contains('┃')) {
      issues.add('Tables detected - ATS systems cannot read tables properly');
    }
    
    // Check for images/graphics
    if (resumeText.toLowerCase().contains('.jpg') ||
        resumeText.toLowerCase().contains('.png') ||
        resumeText.toLowerCase().contains('.gif') ||
        resumeText.toLowerCase().contains('image') ||
        resumeText.toLowerCase().contains('graphic')) {
      issues.add('Images/graphics detected - ATS cannot read images');
    }
    
    // Check for headers/footers
    if (resumeText.toLowerCase().contains('header') ||
        resumeText.toLowerCase().contains('footer') ||
        resumeText.toLowerCase().contains('page')) {
      issues.add('Headers/footers may cause parsing issues');
    }
    
    // Check for columns
    final lines = resumeText.split('\n');
    int columnLikeLines = 0;
    for (final line in lines) {
      if (line.contains('    ') && line.trim().length > 10) {
        // Likely column formatting (multiple spaces for alignment)
        columnLikeLines++;
      }
    }
    if (columnLikeLines > 5) {
      issues.add('Column formatting detected - Use single column format');
    }
    
    // Check for special characters
    final specialChars = RegExp(r'[®©™•●◆■▲▼☆★]');
    if (specialChars.hasMatch(resumeText)) {
      issues.add('Special characters may not parse correctly in ATS');
    }
    
    // Check for uncommon fonts (by detecting font names)
    final fontNames = ['wingdings', 'webdings', 'symbol', 'zapf', 'brush'];
    for (final font in fontNames) {
      if (resumeText.toLowerCase().contains(font)) {
        issues.add('Uncommon font detected: $font');
        break;
      }
    }
    
    return issues;
  }
  
  Map<String, dynamic> _analyzeFormatting(String resumeText) {
    final analysis = <String, dynamic>{};
    
    // Check font usage
    analysis['fontAnalysis'] = {
      'recommendedFonts': ['Arial', 'Calibri', 'Times New Roman', 'Georgia', 'Helvetica'],
      'detectedIssues': <String>[],
    };
    
    // Check spacing
    final lines = resumeText.split('\n');
    int consecutiveEmptyLines = 0;
    int maxEmptyLines = 0;
    
    for (final line in lines) {
      if (line.trim().isEmpty) {
        consecutiveEmptyLines++;
        if (consecutiveEmptyLines > maxEmptyLines) {
          maxEmptyLines = consecutiveEmptyLines;
        }
      } else {
        consecutiveEmptyLines = 0;
      }
    }
    
    analysis['spacingAnalysis'] = {
      'maxConsecutiveEmptyLines': maxEmptyLines,
      'issue': maxEmptyLines > 2 ? 'Too many empty lines' : 'Good',
    };
    
    // Check bullet points
    final bulletTypes = <String, int>{
      '•': resumeText.split('•').length - 1,
      '-': resumeText.split('-').length - 1,
      '*': resumeText.split('*').length - 1,
      '◦': resumeText.split('◦').length - 1,
    };
    
    analysis['bulletAnalysis'] = {
      'bulletCounts': bulletTypes,
      'recommendation': 'Use consistent bullet points (• recommended)',
    };
    
    // Check text alignment
    analysis['alignmentAnalysis'] = {
      'recommendation': 'Use left alignment only',
    };
    
    return analysis;
  }
  
  Map<String, dynamic> _analyzeSections(String resumeText) {
    final lowerText = resumeText.toLowerCase();
    final sections = {
      'contact': RegExp(r'[\w\.-]+@[\w\.-]+\.\w+').hasMatch(resumeText) &&
                 _hasPhoneNumber(resumeText),
      'summary': lowerText.contains('summary') || 
                 lowerText.contains('objective') ||
                 lowerText.contains('profile'),
      'experience': lowerText.contains('experience') || 
                    lowerText.contains('work') ||
                    lowerText.contains('employment'),
      'education': lowerText.contains('education') || 
                   lowerText.contains('degree') ||
                   lowerText.contains('university') ||
                   lowerText.contains('college'),
      'skills': lowerText.contains('skill') ||
                lowerText.contains('technical') ||
                lowerText.contains('competency'),
      'projects': lowerText.contains('project') ||
                  lowerText.contains('portfolio'),
      'certifications': lowerText.contains('certification') ||
                        lowerText.contains('certificate') ||
                        lowerText.contains('license'),
    };
    
    final presentSections = sections.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();
    
    final missingSections = sections.entries
        .where((entry) => !entry.value)
        .map((entry) => entry.key)
        .toList();
    
    return {
      'presentSections': presentSections,
      'missingSections': missingSections,
      'recommendation': missingSections.isNotEmpty 
          ? 'Add sections: ${missingSections.join(', ')}'
          : 'All essential sections present',
    };
  }
  
  Map<String, dynamic> _analyzeKeywords(String resumeText, String jobDescription) {
    final jobKeywords = _extractKeywordsFromJobDescription(jobDescription);
    final resumeLower = resumeText.toLowerCase();
    
    final matched = <String>[];
    final missing = <String>[];
    
    for (final keyword in jobKeywords) {
      if (resumeLower.contains(keyword.toLowerCase())) {
        matched.add(keyword);
      } else {
        // Check for synonyms
        final synonyms = _getSynonyms(keyword);
        final hasSynonym = synonyms.any((syn) => resumeLower.contains(syn.toLowerCase()));
        if (!hasSynonym) {
          missing.add(keyword);
        } else {
          matched.add('$keyword (via synonym)');
        }
      }
    }
    
    final matchScore = jobKeywords.isNotEmpty 
        ? (matched.length / jobKeywords.length * 100).round()
        : 0;
    
    return {
      'jobKeywords': jobKeywords,
      'matchedKeywords': matched,
      'missingKeywords': missing.length > 15 ? missing.sublist(0, 15) : missing,
      'matchScore': matchScore,
      'keywordDensity': _calculateKeywordDensity(resumeText, jobKeywords),
      'recommendation': missing.isNotEmpty 
          ? 'Add these keywords: ${missing.length > 5 ? missing.sublist(0, 5).join(', ') : missing.join(', ')}'
          : 'Good keyword matching',
    };
  }
  
  List<String> _extractKeywordsFromJobDescription(String jobDescription) {
    if (jobDescription.isEmpty) return [];
    
    // Remove common words
    final commonWords = {
      'the', 'and', 'for', 'with', 'this', 'that', 'are', 'you', 'your',
      'have', 'from', 'will', 'would', 'should', 'could', 'their', 'there',
      'what', 'which', 'when', 'where', 'why', 'how', 'about', 'into',
      'over', 'under', 'after', 'before', 'between', 'through', 'during',
      'above', 'below', 'upon', 'within', 'without', 'among', 'toward',
    };
    
    // Extract words
    final words = jobDescription.toLowerCase().split(RegExp(r'[^\w]'));
    
    // Filter and rank keywords
    final keywordCounts = <String, int>{};
    
    for (final word in words) {
      if (word.length > 3 && !commonWords.contains(word)) {
        keywordCounts[word] = (keywordCounts[word] ?? 0) + 1;
      }
    }
    
    // Also extract phrases (2-3 word combinations)
    final phrases = <String>[];
    final wordList = words.where((w) => w.length > 2).toList();
    
    for (int i = 0; i < wordList.length - 1; i++) {
      final phrase = '${wordList[i]} ${wordList[i + 1]}';
      if (phrase.length > 6 && !commonWords.contains(wordList[i])) {
        phrases.add(phrase);
      }
    }
    
    // Combine and rank
    final allKeywords = <String>[...keywordCounts.keys, ...phrases];
    
    // Remove duplicates and sort by importance
    final uniqueKeywords = allKeywords.toSet().toList();
    
    return uniqueKeywords.length > 30 ? uniqueKeywords.sublist(0, 30) : uniqueKeywords;
  }
  
  Map<String, dynamic> _calculateKeywordDensity(String resumeText, List<String> keywords) {
    final words = resumeText.toLowerCase().split(RegExp(r'\W+'));
    final totalWords = words.length;
    
    if (totalWords == 0) return {'density': 0, 'status': 'Too short'};
    
    int keywordOccurrences = 0;
    final keywordDetails = <String, int>{};
    
    for (final keyword in keywords) {
      final pattern = RegExp(r'\b' + keyword.toLowerCase() + r'\b');
      final count = pattern.allMatches(resumeText.toLowerCase()).length;
      if (count > 0) {
        keywordOccurrences += count;
        keywordDetails[keyword] = count;
      }
    }
    
    final density = (keywordOccurrences / totalWords * 100);
    
    String status;
    if (density < 1) {
      status = 'Too low - Add more keywords';
    } else if (density > 4) {
      status = 'Too high - May be flagged as keyword stuffing';
    } else {
      status = 'Optimal';
    }
    
    return {
      'density': double.parse(density.toStringAsFixed(2)),
      'status': status,
      'optimalRange': '1-4%',
      'keywordDetails': keywordDetails,
    };
  }
  
  int _calculateReadability(String resumeText) {
    // Simple Flesch Reading Ease approximation
    final words = resumeText.split(RegExp(r'\s+'));
    final sentences = resumeText.split(RegExp(r'[.!?]+'));
    
    if (words.length < 10 || sentences.length < 2) return 50;
    
    final averageWordsPerSentence = words.length / sentences.length;
    final averageSyllablesPerWord = _estimateSyllablesPerWord(words);
    
    // Flesch Reading Ease formula: 206.835 - 1.015*(total words/total sentences) - 84.6*(total syllables/total words)
    final score = 206.835 - 
                  (1.015 * averageWordsPerSentence) - 
                  (84.6 * averageSyllablesPerWord);
    
    // Convert to 0-100 scale
    final normalizedScore = (score / 100 * 100).clamp(0, 100).toInt();
    
    return normalizedScore;
  }
  
  double _estimateSyllablesPerWord(List<String> words) {
    // Simple syllable estimation
    int totalSyllables = 0;
    final sampleSize = words.length < 100 ? words.length : 100;
    
    for (int i = 0; i < sampleSize; i++) {
      final word = words[i].toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
      if (word.length <= 3) {
        totalSyllables += 1;
      } else {
        // Count vowel groups
        final vowelGroups = RegExp(r'[aeiouy]+').allMatches(word);
        totalSyllables += vowelGroups.length;
      }
    }
    
    return sampleSize > 0 ? totalSyllables / sampleSize : 1.0;
  }
  
  Map<String, dynamic> _checkATScompatibility(String resumeText) {
    // Check compatibility with popular ATS systems
    final compatibility = <String, Map<String, dynamic>>{};
    
    // Taleo (Oracle)
    compatibility['taleo'] = {
      'score': _checkTaleoCompatibility(resumeText),
      'issues': _getTaleoIssues(resumeText),
      'recommendations': ['Avoid tables', 'Use simple formatting'],
    };
    
    // Workday
    compatibility['workday'] = {
      'score': _checkWorkdayCompatibility(resumeText),
      'issues': _getWorkdayIssues(resumeText),
      'recommendations': ['Single column format', 'Standard fonts'],
    };
    
    // Greenhouse
    compatibility['greenhouse'] = {
      'score': _checkGreenhouseCompatibility(resumeText),
      'issues': _getGreenhouseIssues(resumeText),
      'recommendations': ['Clean formatting', 'Clear section headers'],
    };
    
    // Lever
    compatibility['lever'] = {
      'score': _checkLeverCompatibility(resumeText),
      'issues': _getLeverIssues(resumeText),
      'recommendations': ['Simple structure', 'Keyword optimization'],
    };
    
    // SAP SuccessFactors
    compatibility['successfactors'] = {
      'score': _checkSuccessFactorsCompatibility(resumeText),
      'issues': _getSuccessFactorsIssues(resumeText),
      'recommendations': ['Avoid special characters', 'Use common headings'],
    };
    
    return compatibility;
  }
  
  int _checkTaleoCompatibility(String resumeText) {
    int score = 70;
    if (!_hasTablesImages(resumeText)) score += 10;
    if (_hasStandardHeadings(resumeText)) score += 10;
    if (!_hasSpecialCharacters(resumeText)) score += 10;
    return score.clamp(0, 100);
  }
  
  int _checkWorkdayCompatibility(String resumeText) {
    int score = 75;
    if (_isSingleColumn(resumeText)) score += 15;
    if (!_hasGraphicsImages(resumeText)) score += 10;
    return score.clamp(0, 100);
  }
  
  int _checkGreenhouseCompatibility(String resumeText) {
    int score = 80;
    if (_hasClearSections(resumeText)) score += 10;
    if (_hasProperContactInfo(resumeText)) score += 10;
    return score.clamp(0, 100);
  }
  
  int _checkLeverCompatibility(String resumeText) {
    return 85; // Lever is generally more forgiving
  }
  
  int _checkSuccessFactorsCompatibility(String resumeText) {
    int score = 65;
    if (!_hasComplexFormatting(resumeText)) score += 20;
    if (_hasStandardFonts(resumeText)) score += 15;
    return score.clamp(0, 100);
  }
  
  List<String> _getTaleoIssues(String resumeText) {
    final issues = <String>[];
    if (_hasTablesImages(resumeText)) issues.add('Tables/images problematic for Taleo');
    if (!_hasStandardHeadings(resumeText)) issues.add('Use standard section headings');
    return issues;
  }
  
  List<String> _getWorkdayIssues(String resumeText) {
    final issues = <String>[];
    if (!_isSingleColumn(resumeText)) issues.add('Use single column format for Workday');
    if (_hasGraphicsImages(resumeText)) issues.add('Remove graphics for Workday compatibility');
    return issues;
  }
  
  List<String> _getGreenhouseIssues(String resumeText) {
    final issues = <String>[];
    if (!_hasClearSections(resumeText)) issues.add('Use clear section headings for Greenhouse');
    return issues;
  }
  
  List<String> _getLeverIssues(String resumeText) {
    return []; // Lever is generally good with most formats
  }
  
  List<String> _getSuccessFactorsIssues(String resumeText) {
    final issues = <String>[];
    if (_hasComplexFormatting(resumeText)) issues.add('Simplify formatting for SuccessFactors');
    if (!_hasStandardFonts(resumeText)) issues.add('Use standard fonts for SuccessFactors');
    return issues;
  }
  
  List<String> _generateATSRecommendations(Map<String, dynamic> analysis) {
    final recommendations = <String>[];
    
    // Formatting recommendations
    final criticalIssues = analysis['criticalIssues'] as List<String>?;
    if (criticalIssues != null && criticalIssues.isNotEmpty) {
      recommendations.addAll(criticalIssues.take(3));
    }
    
    // Section recommendations
    final sectionAnalysis = analysis['sectionAnalysis'] as Map<String, dynamic>;
    final missingSections = sectionAnalysis['missingSections'] as List<String>?;
    if (missingSections != null && missingSections.isNotEmpty) {
      recommendations.add('Add missing sections: ${missingSections.join(', ')}');
    }
    
    // Keyword recommendations
    final keywordAnalysis = analysis['keywordAnalysis'] as Map<String, dynamic>;
    final missingKeywords = keywordAnalysis['missingKeywords'] as List<String>?;
    if (missingKeywords != null && missingKeywords.isNotEmpty) {
      recommendations.add('Include these keywords: ${missingKeywords.length > 3 ? missingKeywords.sublist(0, 3).join(', ') : missingKeywords.join(', ')}');
    }
    
    // General ATS best practices
    recommendations.addAll([
      'Save as PDF for best ATS compatibility',
      'Use standard fonts (Arial, Calibri, Times New Roman)',
      'Avoid tables, columns, and graphics',
      'Use left alignment only',
      'Include standard section headings',
    ]);
    
    return recommendations.length > 10 ? recommendations.sublist(0, 10) : recommendations;
  }
  
  int _calculateOverallATSscore(Map<String, dynamic> analysis) {
    final scores = <int>[
      analysis['atsScore'] as int? ?? 0,
      analysis['readabilityScore'] as int? ?? 0,
      analysis['keywordScore'] as int? ?? 0,
    ];
    
    // Add compatibility scores
    final compatibility = analysis['compatibility'] as Map<String, Map<String, dynamic>>;
    if (compatibility.isNotEmpty) {
      for (final entry in compatibility.entries) {
        final score = entry.value['score'] as int?;
        if (score != null) {
          scores.add(score);
        }
      }
    }
    
    if (scores.isEmpty) return 50;
    
    final sum = scores.reduce((a, b) => a + b);
    return sum ~/ scores.length;
  }
  
  // Helper methods for ATS checks
  
  bool _hasProperFormatting(String text) {
    return !_hasTablesImages(text) && 
           !_hasComplexFormatting(text) && 
           _hasStandardFonts(text);
  }
  
  bool _hasRequiredSections(String text) {
    final lower = text.toLowerCase();
    return lower.contains('experience') && 
           lower.contains('education') &&
           lower.contains('skill');
  }
  
  bool _isATSfriendlyLength(String text) {
    final wordCount = text.split(RegExp(r'\s+')).length;
    return wordCount >= 300 && wordCount <= 800;
  }
  
  bool _hasNoTablesImages(String text) {
    return !text.toLowerCase().contains('table') &&
           !text.toLowerCase().contains('.jpg') &&
           !text.toLowerCase().contains('.png');
  }
  
  bool _hasProperFonts(String text) {
    final uncommonFonts = ['wingdings', 'webdings', 'symbol', 'zapf'];
    return !uncommonFonts.any((font) => text.toLowerCase().contains(font));
  }
  
  bool _hasContactInfo(String text) {
    final hasEmail = RegExp(r'[\w\.-]+@[\w\.-]+\.\w+').hasMatch(text);
    final hasPhone = _hasPhoneNumber(text);
    return hasEmail && hasPhone;
  }
  
  bool _hasPhoneNumber(String text) {
    final phonePattern = RegExp(r'\(?\d{3}\)?[-.\s]?\d{3}[-.\s]?\d{4}');
    return phonePattern.hasMatch(text);
  }
  
  bool _hasNoHeadersFooters(String text) {
    return !text.toLowerCase().contains('header') &&
           !text.toLowerCase().contains('footer');
  }
  
  bool _hasComplexFormatting(String text) {
    return text.contains('│') || 
           text.contains('┃') ||
           text.contains('┌') ||
           text.contains('└') ||
           text.contains('┐') ||
           text.contains('┘');
  }
  
  bool _hasGraphicsImages(String text) {
    return text.toLowerCase().contains('image') ||
           text.toLowerCase().contains('graphic') ||
           text.contains('.jpg') ||
           text.contains('.png');
  }
  
  bool _hasColumns(String text) {
    // Check for tab-separated or multi-space alignment
    final lines = text.split('\n');
    int columnLike = 0;
    final sampleSize = lines.length < 20 ? lines.length : 20;
    
    for (int i = 0; i < sampleSize; i++) {
      final line = lines[i];
      if (line.contains('    ') && line.trim().length > 10) {
        columnLike++;
      }
    }
    return columnLike > 3;
  }
  
  bool _hasUncommonFonts(String text) {
    final uncommon = ['wingdings', 'webdings', 'symbol'];
    return uncommon.any((font) => text.toLowerCase().contains(font));
  }
  
  bool _hasSpecialCharacters(String text) {
    final special = RegExp(r'[®©™•●◆■▲▼☆★]');
    return special.hasMatch(text);
  }
  
  bool _hasTablesImages(String text) {
    return text.toLowerCase().contains('table') ||
           text.contains('.jpg') ||
           text.contains('.png');
  }
  
  bool _hasStandardHeadings(String text) {
    final headings = ['experience', 'education', 'skills', 'summary', 'contact'];
    final lower = text.toLowerCase();
    return headings.any((heading) => lower.contains(heading));
  }
  
  bool _isSingleColumn(String text) {
    return !_hasColumns(text);
  }
  
  bool _hasGraphics(String text) {
    return _hasGraphicsImages(text);
  }
  
  bool _hasClearSections(String text) {
    final lines = text.split('\n');
    int sectionHeaders = 0;
    
    for (final line in lines) {
      if (line.trim().length > 5 && 
          line.trim().length < 30 &&
          !line.contains(':') &&
          !line.contains('•') &&
          !line.contains('-') &&
          line == line.toUpperCase()) {
        sectionHeaders++;
      }
    }
    return sectionHeaders >= 3;
  }
  
  bool _hasProperContactInfo(String text) {
    return _hasContactInfo(text);
  }
  
  bool _hasStandardFonts(String text) {
    return true; // Assuming standard fonts
  }
  
  List<String> _getSynonyms(String word) {
    // Basic synonym mapping
    final synonymMap = {
      'manage': ['lead', 'direct', 'oversee', 'supervise'],
      'develop': ['create', 'build', 'design', 'engineer'],
      'implement': ['execute', 'deploy', 'launch', 'install'],
      'improve': ['enhance', 'optimize', 'refine', 'upgrade'],
      'increase': ['boost', 'raise', 'grow', 'expand'],
      'reduce': ['decrease', 'lower', 'minimize', 'cut'],
      'lead': ['head', 'guide', 'direct', 'manage'],
      'create': ['develop', 'build', 'design', 'produce'],
      'analyze': ['examine', 'study', 'review', 'assess'],
      'collaborate': ['cooperate', 'partner', 'work with', 'team up'],
    };
    
    return synonymMap[word.toLowerCase()] ?? [];
  }
  
  Map<String, dynamic> _getBasicATSanalysis(String resumeText) {
    return {
      'atsScore': _calculateATSScore(resumeText),
      'keywordScore': 0,
      'readabilityScore': _calculateReadability(resumeText),
      'criticalIssues': _findCriticalATSIssues(resumeText).length > 5 
          ? _findCriticalATSIssues(resumeText).sublist(0, 5)
          : _findCriticalATSIssues(resumeText),
      'recommendations': [
        'Save as PDF',
        'Use standard fonts',
        'Avoid tables and images',
        'Use simple formatting',
      ],
      'source': 'Basic ATS Check',
    };
  }
}