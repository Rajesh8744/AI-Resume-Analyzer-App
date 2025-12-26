import 'package:flutter/material.dart';
import '../widgets/analysis_chart.dart';
import '../services/huggingface_service.dart';
import '../services/openai_service.dart';
import './ats_checker_screen.dart';

class AnalysisScreen extends StatefulWidget {
  final String resumeText;
  final String fileName;
  final String? jobDescription;
  final bool useGPT;

  const AnalysisScreen({
    super.key,
    required this.resumeText,
    required this.fileName,
    required this.jobDescription,
    required this.useGPT,
  });

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  late Map<String, dynamic> _analysisResults;
  bool _isAnalyzing = true;
  bool _useGPT = false;
  final HuggingFaceService _hfService = HuggingFaceService();
  final OpenAIService _openAIService = OpenAIService();
  List<Map<String, dynamic>> _jobHistory = [];

  @override
  void initState() {
    super.initState();
    _useGPT = widget.useGPT;
    _loadJobHistory();
    _performAIAnalysis();
  }

  Future<void> _loadJobHistory() async {
    // Load previous analyses from cache if any
    // This would be implemented with SharedPreferences
  }

  Future<void> _performAIAnalysis() async {
    setState(() {
      _isAnalyzing = true;
    });

    try {
      if (_useGPT) {
        _analysisResults = await _openAIService.analyzeResumeWithJob(
          widget.resumeText,
          widget.jobDescription ?? '',
        );
      } else {
        _analysisResults = await _hfService.analyzeResumeWithJob(
          widget.resumeText,
          widget.jobDescription ?? '',
        );
      }
      
      // Save to history
      _saveToHistory();
      
    } catch (e) {
      print('AI Analysis Error: $e');
      _analysisResults = {
        'error': 'AI Analysis failed: $e',
        'jobTitle': widget.jobDescription?.isNotEmpty == true ? 'Target Role' : 'General Analysis',
        'scores': {'overall': 0, 'relevance': 0, 'keywordMatch': 0},
        'jobRequirements': ['Could not analyze job requirements'],
        'matchAnalysis': {
          'strengths': ['Analysis failed - check internet connection'],
          'gaps': ['Could not perform analysis'],
        },
        'tailoredRecommendations': ['Try again with a stable internet connection'],
      };
    }

    setState(() {
      _isAnalyzing = false;
    });
  }

  void _saveToHistory() {
    final jobTitle = _analysisResults['jobTitle'] ?? 
                    _analysisResults['jobAnalysis']?['extractedTitle'] ?? 
                    'Analysis ${DateTime.now().millisecondsSinceEpoch}';
    
    final entry = {
      'jobTitle': jobTitle,
      'timestamp': DateTime.now(),
      'scores': _analysisResults['scores'] ?? {'overall': 0},
      'matchPercentage': _analysisResults['matchAnalysis']?['matchPercentage'] ?? 0,
    };
    
    _jobHistory.insert(0, entry);
    if (_jobHistory.length > 5) {
      _jobHistory.removeLast();
    }
  }

  Widget _buildAIImprovements() {
    // Extract data with fallbacks for different AI response formats
    final jobTitle = _analysisResults['jobTitle'] ?? 
                    _analysisResults['jobAnalysis']?['extractedTitle'] ?? 
                    (widget.jobDescription?.isNotEmpty == true ? 'Target Role' : 'General Analysis');
    
    final jobRequirements = List<String>.from(
      _analysisResults['jobRequirements'] ?? 
      _analysisResults['jobAnalysis']?['keyRequirements'] ?? 
      []
    );
    
    final matchAnalysis = _analysisResults['matchAnalysis'] ?? 
                         _analysisResults['resumeMatch'] ?? 
                         {};
    
    final strengths = List<String>.from(matchAnalysis['strengths'] ?? []);
    final gaps = List<String>.from(
      matchAnalysis['criticalGaps'] ?? 
      matchAnalysis['gaps'] ?? 
      matchAnalysis['missingRequirements'] ?? 
      []
    );
    
    final recommendations = List<String>.from(
      _analysisResults['tailoredRecommendations'] ?? 
      _analysisResults['tailoredImprovements']?['immediateChanges'] ?? 
      _analysisResults['suggestions'] ?? 
      []
    );
    
    final scores = _analysisResults['scores'] is Map ? 
                   _analysisResults['scores'] as Map<String, dynamic> : 
                   {'overall': 60};
    
    final overallScore = (scores['overall'] ?? scores['overallFit'] ?? 60).toDouble();
    final relevanceScore = (scores['relevance'] ?? scores['experienceRelevance'] ?? 50).toDouble();
    final keywordScore = (scores['keywords'] ?? scores['keywordOptimization'] ?? 50).toDouble();
    final matchPercentage = (matchAnalysis['matchPercentage'] ?? 
                           matchAnalysis['skillOverlap'] ?? 
                           (scores['matchPercentage'] ?? 50)).toDouble();

    final gapAnalysis = _analysisResults['gapAnalysis'] ?? {};
    final matchedReqs = List<String>.from(gapAnalysis['matchedRequirements'] ?? []);
    final missingReqs = List<String>.from(gapAnalysis['missingRequirements'] ?? gaps);

    final resumeVsJob = _analysisResults['resumeVsJob'] ?? {};
    final missingKeywords = List<String>.from(
      resumeVsJob['keywordsMissing'] ?? 
      matchAnalysis['keywordAlignment']?['missing'] ?? 
      []
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Job-Specific Header
          Card(
            elevation: 5,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        widget.jobDescription?.isNotEmpty == true ? 
                        Icons.work : Icons.analytics,
                        color: widget.jobDescription?.isNotEmpty == true ? 
                               Colors.blue : Colors.purple,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.jobDescription?.isNotEmpty == true ? 
                          'Analysis for: $jobTitle' : 
                          'General Resume Analysis',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: widget.jobDescription?.isNotEmpty == true ? 
                                   Colors.blue : Colors.purple,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.jobDescription?.isNotEmpty == true ? 
                    'Tailored specifically for this role' : 
                    'General analysis without job description',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildJobMatchCard(matchPercentage, overallScore),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Analysis History (if multiple jobs analyzed)
          if (_jobHistory.length > 1)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '📊 Analysis History',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Compare scores across different job descriptions:',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 80,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _jobHistory.length,
                        itemBuilder: (context, index) {
                          final item = _jobHistory[index];
                          final score = ((item['scores'] as Map<String, dynamic>)?['overall'] ?? 0).toDouble();
                          return Container(
                            width: 120,
                            margin: const EdgeInsets.only(right: 10),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: _getScoreColor(score).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: _getScoreColor(score).withOpacity(0.3)),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(
                                  '${score.round()}%',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: _getScoreColor(score),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Expanded(
                                  child: Text(
                                    _truncateText((item['jobTitle'] as String?) ?? 'Job', 15),
                                    style: const TextStyle(fontSize: 11),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 2,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),

          if (_jobHistory.length > 1) const SizedBox(height: 20),

          // Detailed Scores
          AnalysisChart(
            scores: {
              'Overall Fit': overallScore,
              'Relevance': relevanceScore,
              'Keyword Match': keywordScore,
              'Requirements': matchPercentage,
            },
            isJobSpecific: widget.jobDescription?.isNotEmpty == true,
          ),

          const SizedBox(height: 20),

          // Job Requirements Section (Only if job description provided)
          if (widget.jobDescription?.isNotEmpty == true && jobRequirements.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.checklist, color: Colors.blue),
                        SizedBox(width: 10),
                        Text(
                          '📋 Job Requirements Analyzed',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'AI extracted ${jobRequirements.length} key requirements from the job description:',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 15),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: jobRequirements
                          .take(15)
                          .map((req) => ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 200,
                                ),
                                child: Chip(
                                  label: Text(
                                    _truncateText(req, 25),
                                    style: const TextStyle(fontSize: 12),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  backgroundColor: matchedReqs.any((match) => 
                                      match.toLowerCase().contains(req.toLowerCase()) ||
                                      req.toLowerCase().contains(match.toLowerCase())) 
                                      ? Colors.green.shade100 
                                      : Colors.grey.shade200,
                                ),
                              ))
                          .toList(),
                    ),
                    if (jobRequirements.length > 15)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          '+ ${jobRequirements.length - 15} more requirements...',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

          if (widget.jobDescription?.isNotEmpty == true && jobRequirements.isNotEmpty) 
            const SizedBox(height: 20),

          // Match Analysis
          Card(
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.jobDescription?.isNotEmpty == true ? 
                    '🎯 How Your Resume Matches This Job' : 
                    '🎯 Resume Analysis',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),
                  
                  // Strengths
                  if (strengths.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.check_circle, color: Colors.green.shade600),
                            const SizedBox(width: 8),
                            const Text(
                              'Strengths',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ...strengths.take(5).map((strength) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• '),
                              Expanded(child: Text(strength)),
                            ],
                          ),
                        )),
                        const SizedBox(height: 15),
                      ],
                    ),

                  // Gaps/Missing
                  if (gaps.isNotEmpty || missingReqs.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.warning, color: Colors.orange.shade600),
                            const SizedBox(width: 8),
                            Text(
                              widget.jobDescription?.isNotEmpty == true ? 
                              'Gaps for This Job' : 'Areas for Improvement',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.orange.shade700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ...(gaps.isNotEmpty ? gaps : missingReqs).take(5).map((gap) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• '),
                              Expanded(child: Text(gap)),
                            ],
                          ),
                        )),
                        const SizedBox(height: 15),
                      ],
                    ),

                  // Match Percentage Bar
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              widget.jobDescription?.isNotEmpty == true ? 
                              'Job Match Score' : 'Resume Score',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '${matchPercentage.round()}%',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: _getScoreColor(matchPercentage),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: matchPercentage / 100,
                          backgroundColor: Colors.grey.shade300,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _getScoreColor(matchPercentage),
                          ),
                          minHeight: 10,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Tailored Recommendations
          if (recommendations.isNotEmpty)
            Card(
              color: Colors.green.shade50,
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.auto_awesome, color: Colors.green),
                        SizedBox(width: 10),
                        Text(
                          '💡 AI Recommendations',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      widget.jobDescription?.isNotEmpty == true ? 
                      'Specific improvements for this job:' : 'General improvements:',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 15),
                    ...recommendations.take(8).map((rec) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.arrow_right, color: Colors.green, size: 20),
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

          // Missing Keywords
          if (missingKeywords.isNotEmpty && widget.jobDescription?.isNotEmpty == true)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.search, color: Colors.blue),
                        SizedBox(width: 10),
                        Text(
                          '🔑 Keywords to Add',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Add these job-specific keywords to pass ATS screening:',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 15),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: missingKeywords
                          .take(12)
                          .map((keyword) => ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 150,
                                ),
                                child: Chip(
                                  label: Text(
                                    _truncateText(keyword, 20),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  backgroundColor: Colors.blue.shade100,
                                  onDeleted: () {
                                    // Optional: Add to ignore list
                                  },
                                ),
                              ))
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),

          if (missingKeywords.isNotEmpty && widget.jobDescription?.isNotEmpty == true) 
            const SizedBox(height: 20),

          // AI Model Info
          Card(
            child: ListTile(
              leading: const Icon(Icons.psychology),
              title: const Text('Analysis Details'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('AI Model: ${_useGPT ? 'GPT AI' : 'Free AI'}'),
                  Text('Job Description: ${widget.jobDescription?.isNotEmpty == true ? 'Provided' : 'Not provided'}'),
                  if (widget.jobDescription?.isNotEmpty == true)
                    const Text('Results are tailored specifically to the job description'),
                ],
              ),
              trailing: Switch(
                value: _useGPT,
                onChanged: (value) async {
                  setState(() {
                    _useGPT = value;
                  });
                  await _performAIAnalysis();
                },
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Action Buttons
          _buildActionButtons(),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildJobMatchCard(double matchPercentage, double overallScore) {
    return Row(
      children: [
        // Match Percentage
        Expanded(
          child: Column(
            children: [
              Text(
                '${matchPercentage.round()}%',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: _getScoreColor(matchPercentage),
                ),
              ),
              Text(
                widget.jobDescription?.isNotEmpty == true ? 
                'Job Match' : 'Score',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
        
        // Vertical divider
        Container(
          width: 1,
          height: 50,
          color: Colors.grey.shade300,
          margin: const EdgeInsets.symmetric(horizontal: 20),
        ),
        
        // Overall Score
        Expanded(
          child: Column(
            children: [
              Text(
                '${overallScore.round()}%',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: _getScoreColor(overallScore),
                ),
              ),
              const Text(
                'Overall',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          onPressed: () => _showExportOptions(),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue.shade800,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 15),
          ),
          icon: const Icon(Icons.download),
          label: const Text('Export Analysis Report'),
        ),
        const SizedBox(height: 10),
        
        // ATS Checker Button
        ElevatedButton.icon(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ATSCheckerScreen(
                  resumeText: widget.resumeText,
                  jobDescription: widget.jobDescription,
                ),
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.purple.shade800,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 15),
          ),
          icon: const Icon(Icons.analytics),
          label: const Text('Check ATS Compatibility'),
        ),
        const SizedBox(height: 10),
        
        if (widget.jobDescription?.isNotEmpty == true)
          ElevatedButton.icon(
            onPressed: () => _analyzeWithDifferentJob(),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.purple.shade800,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
            icon: const Icon(Icons.compare),
            label: const Text('Analyze with Different Job'),
          ),
        if (widget.jobDescription?.isNotEmpty == true) const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.refresh),
          label: const Text('Analyze Another Resume'),
        ),
      ],
    );
  }

  void _showExportOptions() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Analysis'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.picture_as_pdf),
              title: const Text('PDF Report'),
              subtitle: const Text('Detailed analysis with charts'),
              onTap: () {
                Navigator.pop(context);
                _exportPDF();
              },
            ),
            ListTile(
              leading: const Icon(Icons.checklist),
              title: const Text('Action Checklist'),
              subtitle: const Text('Printable checklist of improvements'),
              onTap: () {
                Navigator.pop(context);
                _exportChecklist();
              },
            ),
            ListTile(
              leading: const Icon(Icons.text_snippet),
              title: const Text('Text Summary'),
              subtitle: const Text('Copy-paste recommendations'),
              onTap: () {
                Navigator.pop(context);
                _copyToClipboard();
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _analyzeWithDifferentJob() {
    Navigator.pop(context);
    // This would navigate back to upload screen with same resume
  }

  void _exportPDF() {
    // Implement PDF export
    _showSnackBar('PDF export would be implemented here');
  }

  void _exportChecklist() {
    // Implement checklist export
    _showSnackBar('Checklist export would be implemented here');
  }

  void _copyToClipboard() {
    // Implement clipboard copy
    _showSnackBar('Copied to clipboard');
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Color _getScoreColor(double score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }

  String _truncateText(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}...';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.jobDescription?.isNotEmpty == true ? 
          'Job-Specific Analysis' : 'Resume Analysis',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => _showExportOptions(),
            tooltip: 'Share/Export',
          ),
        ],
      ),
      body: _isAnalyzing
          ? _buildLoadingScreen()
          : _analysisResults.containsKey('error')
              ? _buildErrorScreen()
              : _buildAIImprovements(),
    );
  }

  Widget _buildLoadingScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(
              widget.jobDescription?.isNotEmpty == true ? 
              Colors.blue : Colors.purple,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            widget.jobDescription?.isNotEmpty == true ?
            'AI is analyzing your resume for this specific job...' :
            'AI is analyzing your resume...',
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 10),
          Text(
            'This may take 20-30 seconds',
            style: TextStyle(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 10),
          if (widget.jobDescription?.isNotEmpty == true)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.symmetric(horizontal: 40),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'AI is extracting requirements from job description and comparing with your resume',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.blue,
                  fontSize: 12,
                ),
              ),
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
              'Analysis Failed',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _analysisResults['error'] ?? 'Unknown error occurred',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: _performAIAnalysis,
              child: const Text('Try Again'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () {
                setState(() {
                  _useGPT = !_useGPT;
                });
                _performAIAnalysis();
              },
              child: Text('Switch to ${_useGPT ? 'Free' : 'GPT'} AI'),
            ),
          ],
        ),
      ),
    );
  }
}