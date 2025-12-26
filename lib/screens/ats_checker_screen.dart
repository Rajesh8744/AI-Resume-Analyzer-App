import 'package:flutter/material.dart';
import '../services/ats_checker_service.dart';

class ATSCheckerScreen extends StatefulWidget {
  final String resumeText;
  final String? jobDescription;
  
  const ATSCheckerScreen({
    super.key,
    required this.resumeText,
    this.jobDescription,
  });
  
  @override
  State<ATSCheckerScreen> createState() => _ATSCheckerScreenState();
}

class _ATSCheckerScreenState extends State<ATSCheckerScreen> {
  late Map<String, dynamic> _atsAnalysis;
  bool _isChecking = true;
  final ATSCheckerService _atsService = ATSCheckerService();
  
  @override
  void initState() {
    super.initState();
    _performATSCheck();
  }
  
  Future<void> _performATSCheck() async {
    setState(() {
      _isChecking = true;
    });
    
    try {
      _atsAnalysis = await _atsService.checkATSCompatibility(
        widget.resumeText,
        jobDescription: widget.jobDescription ?? '',
      );
    } catch (e) {
      _atsAnalysis = {
        'error': 'ATS Check failed: $e',
        'atsScore': 0,
        'recommendations': ['Could not perform ATS check'],
      };
    }
    
    setState(() {
      _isChecking = false;
    });
  }
  
  Widget _buildATSResults() {
    final atsScore = (_atsAnalysis['atsScore'] ?? 0).toDouble();
    final overallScore = (_atsAnalysis['overallScore'] ?? atsScore).toDouble();
    final criticalIssues = List<String>.from(_atsAnalysis['criticalIssues'] ?? []);
    final recommendations = List<String>.from(_atsAnalysis['recommendations'] ?? []);
    final compatibility = _atsAnalysis['compatibility'] as Map<String, dynamic>? ?? {};
    final keywordAnalysis = _atsAnalysis['keywordAnalysis'] as Map<String, dynamic>? ?? {};
    final formattingAnalysis = _atsAnalysis['formattingAnalysis'] as Map<String, dynamic>? ?? {};
    final sectionAnalysis = _atsAnalysis['sectionAnalysis'] as Map<String, dynamic>? ?? {};
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ATS Score Card
          Card(
            elevation: 5,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    'ATS Compatibility Score',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 150,
                        height: 150,
                        child: CircularProgressIndicator(
                          value: overallScore / 100,
                          strokeWidth: 15,
                          backgroundColor: Colors.grey.shade200,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _getScoreColor(overallScore),
                          ),
                        ),
                      ),
                      Column(
                        children: [
                          Text(
                            '${overallScore.round()}%',
                            style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _getATSscoreLabel(overallScore),
                            style: TextStyle(
                              color: _getScoreColor(overallScore),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    _getATSscoreDescription(overallScore),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 20),
          
          // Critical Issues
          if (criticalIssues.isNotEmpty)
            Card(
              color: Colors.red.shade50,
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.warning, color: Colors.red),
                        SizedBox(width: 10),
                        Text(
                          '🚨 Critical ATS Issues',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...criticalIssues.map((issue) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.close, color: Colors.red, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              issue,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                    )),
                  ],
                ),
              ),
            ),
          
          if (criticalIssues.isNotEmpty) const SizedBox(height: 20),
          
          // ATS System Compatibility
          if (compatibility.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '🤖 ATS System Compatibility',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'How your resume performs in popular ATS systems:',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 15),
                    ...compatibility.entries.map((entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 120,
                            child: Text(
                              '${_capitalize(entry.key)}:',
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                          ),
                          Expanded(
                            child: LinearProgressIndicator(
                              value: (entry.value['score'] ?? 0).toDouble() / 100,
                              backgroundColor: Colors.grey.shade200,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                _getScoreColor((entry.value['score'] ?? 0).toDouble()),
                              ),
                              minHeight: 8,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '${(entry.value['score'] ?? 0).round()}%',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _getScoreColor((entry.value['score'] ?? 0).toDouble()),
                            ),
                          ),
                        ],
                      ),
                    )),
                  ],
                ),
              ),
            ),
          
          if (compatibility.isNotEmpty) const SizedBox(height: 20),
          
          // Keyword Analysis
          if (keywordAnalysis.isNotEmpty && widget.jobDescription?.isNotEmpty == true)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '🔑 Keyword Analysis',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (keywordAnalysis['matchScore'] != null)
                      Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Job Description Match:'),
                              Text(
                                '${keywordAnalysis['matchScore']}%',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: _getScoreColor((keywordAnalysis['matchScore'] ?? 0).toDouble()),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    if (keywordAnalysis['keywordDensity'] != null)
                      Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Keyword Density:'),
                              Text(
                                '${keywordAnalysis['keywordDensity']['density']}%',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: _getKeywordDensityColor(keywordAnalysis['keywordDensity']['density']),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            'Status: ${keywordAnalysis['keywordDensity']['status']}',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    if (keywordAnalysis['missingKeywords'] != null && 
                        (keywordAnalysis['missingKeywords'] as List).isNotEmpty)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Missing Keywords:',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: (keywordAnalysis['missingKeywords'] as List)
                                .take(10)
                                .map((keyword) => Chip(
                                      label: Text(keyword.toString()),
                                      backgroundColor: Colors.orange.shade100,
                                    ))
                                .toList(),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          
          if (keywordAnalysis.isNotEmpty && widget.jobDescription?.isNotEmpty == true) 
            const SizedBox(height: 20),
          
          // Formatting Analysis
          if (formattingAnalysis.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '📐 Formatting Analysis',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (formattingAnalysis['fontAnalysis'] != null)
                      _buildAnalysisItem(
                        'Fonts',
                        formattingAnalysis['fontAnalysis']['recommendedFonts']?.join(', ') ?? '',
                        Icons.format_size,
                      ),
                    if (formattingAnalysis['spacingAnalysis'] != null)
                      _buildAnalysisItem(
                        'Spacing',
                        formattingAnalysis['spacingAnalysis']['issue'] ?? '',
                        Icons.space_bar,
                      ),
                    if (formattingAnalysis['bulletAnalysis'] != null)
                      _buildAnalysisItem(
                        'Bullet Points',
                        formattingAnalysis['bulletAnalysis']['recommendation'] ?? '',
                        Icons.format_list_bulleted,
                      ),
                  ],
                ),
              ),
            ),
          
          if (formattingAnalysis.isNotEmpty) const SizedBox(height: 20),
          
          // Section Analysis
          if (sectionAnalysis.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '📋 Section Analysis',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (sectionAnalysis['presentSections'] != null)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Present Sections:',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: (sectionAnalysis['presentSections'] as List)
                                .map((section) => Chip(
                                      label: Text(_capitalize(section)),
                                      backgroundColor: Colors.green.shade100,
                                    ))
                                .toList(),
                          ),
                        ],
                      ),
                    if (sectionAnalysis['missingSections'] != null && 
                        (sectionAnalysis['missingSections'] as List).isNotEmpty)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 15),
                          const Text(
                            'Missing Sections:',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: (sectionAnalysis['missingSections'] as List)
                                .map((section) => Chip(
                                      label: Text(_capitalize(section)),
                                      backgroundColor: Colors.orange.shade100,
                                    ))
                                .toList(),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          
          const SizedBox(height: 20),
          
          // Recommendations
          if (recommendations.isNotEmpty)
            Card(
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.lightbulb, color: Colors.blue),
                        SizedBox(width: 10),
                        Text(
                          '💡 ATS Optimization Tips',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...recommendations.map((rec) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check_circle, color: Colors.blue, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              rec,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                    )),
                  ],
                ),
              ),
            ),
          
          const SizedBox(height: 20),
          
          // Source Info
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.info, color: Colors.grey, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Analysis by: ${_atsAnalysis['source'] ?? 'ATS Checker'}',
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 30),
        ],
      ),
    );
  }
  
  Widget _buildAnalysisItem(String title, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Text(
                  value,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Color _getScoreColor(double score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }
  
  Color _getKeywordDensityColor(double density) {
    if (density >= 1 && density <= 4) return Colors.green;
    if (density < 1) return Colors.orange;
    return Colors.red; // >4% is too high
  }
  
  String _getATSscoreLabel(double score) {
    if (score >= 85) return 'Excellent';
    if (score >= 70) return 'Good';
    if (score >= 50) return 'Fair';
    return 'Poor';
  }
  
  String _getATSscoreDescription(double score) {
    if (score >= 85) return 'Your resume is highly compatible with ATS systems';
    if (score >= 70) return 'Good ATS compatibility with minor improvements needed';
    if (score >= 50) return 'Needs significant improvements for ATS compatibility';
    return 'Major ATS compatibility issues detected';
  }
  
  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ATS Compatibility Check'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _performATSCheck,
            tooltip: 'Re-check',
          ),
        ],
      ),
      body: _isChecking
          ? _buildLoadingScreen()
          : _atsAnalysis.containsKey('error')
              ? _buildErrorScreen()
              : _buildATSResults(),
    );
  }
  
  Widget _buildLoadingScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.shade800),
          ),
          const SizedBox(height: 20),
          const Text(
            'Checking ATS Compatibility...',
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 10),
          Text(
            'Analyzing formatting, keywords, and structure',
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
  
  Widget _buildErrorScreen() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 80,
              color: Colors.red,
            ),
            const SizedBox(height: 20),
            const Text(
              'ATS Check Failed',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _atsAnalysis['error'],
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: _performATSCheck,
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}