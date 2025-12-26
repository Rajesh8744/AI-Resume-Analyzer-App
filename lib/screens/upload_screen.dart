import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:read_pdf_text/read_pdf_text.dart';
import 'analysis_screen.dart';
import 'package:ai_resume_analyzer/services/openai_service.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  File? _selectedFile;
  String? _fileName;
  bool _isUploading = false;
  String _uploadStatus = '';
  String _jobDescription = '';
  final OpenAIService _openAIService = OpenAIService();
  final TextEditingController _jobDescController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _jobDescController.addListener(() {
      setState(() {
        _jobDescription = _jobDescController.text;
      });
    });
  }

  @override
  void dispose() {
    _jobDescController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'txt', 'doc', 'docx'],
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        PlatformFile platformFile = result.files.first;
        
        setState(() {
          _selectedFile = File(platformFile.path!);
          _fileName = platformFile.name;
          _uploadStatus = '';
        });
      }
    } catch (e) {
      setState(() {
        _uploadStatus = 'Error picking file: $e';
      });
      _showSnackBar('Error: Could not pick file');
    }
  }

  Future<String> _extractTextFromPDF(File file) async {
    try {
      final text = await ReadPdfText.getPDFtext(file.path);
      if (text.isEmpty || text.length < 50) {
        throw Exception('PDF appears to be empty or contains only images');
      }
      return text;
    } catch (e) {
      print('PDF extraction error: $e');
      
      // Fallback: Try to read as text
      try {
        final bytes = await file.readAsBytes();
        final decodedText = utf8.decode(bytes, allowMalformed: true);
        if (decodedText.length > 100) {
          return decodedText;
        }
      } catch (e2) {
        print('Fallback extraction error: $e2');
      }
      
      throw Exception('Could not extract text from PDF. Please ensure it has selectable text (not scanned).');
    }
  }

  Future<String> _extractTextFromFile() async {
    if (_selectedFile == null) return '';
    
    final extension = _fileName?.split('.').last.toLowerCase() ?? '';
    
    try {
      if (extension == 'pdf') {
        return await _extractTextFromPDF(_selectedFile!);
      } else if (extension == 'txt') {
        return await _selectedFile!.readAsString();
      } else {
        // For DOC/DOCX, try to read as text
        return await _selectedFile!.readAsString();
      }
    } catch (e) {
      throw Exception('Could not read file: $e');
    }
  }

  Future<void> _analyzeResume() async {
    if (_selectedFile == null) {
      _showSnackBar('Please select a file first');
      return;
    }

    setState(() {
      _isUploading = true;
      _uploadStatus = 'Extracting text from file...';
    });

    try {
      // Extract text from the file
      final resumeText = await _extractTextFromFile();
      
      if (resumeText.isEmpty || resumeText.length < 100) {
        throw Exception('Could not extract meaningful text from the file. Please try a different file.');
      }
      
      setState(() {
        _uploadStatus = 'Analyzing with GPT AI...';
      });
      
      // Navigate to analysis screen with both resume text and job description
      if (!mounted) return;
      
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => AnalysisScreen(
            resumeText: resumeText,
            fileName: _fileName!,
            jobDescription: _jobDescription,
            useGPT: true, // Always use GPT AI
          ),
        ),
      );
      
    } catch (e) {
      setState(() {
        _isUploading = false;
        _uploadStatus = 'Error: ${e.toString()}';
      });
      
      _showSnackBar('Analysis failed: $e');
      
      // If error is about PDF extraction, show specific advice
      if (e.toString().contains('PDF') || e.toString().contains('extract')) {
        _showSnackBar('Tip: Ensure your PDF has selectable text (not scanned)');
      }
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: message.contains('Error') || message.contains('failed') 
            ? Colors.red 
            : Colors.blue,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _loadExampleJobDescription(String example) {
    setState(() {
      _jobDescription = example;
      _jobDescController.text = example;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Upload Resume'),
        backgroundColor: const Color(0xFF4361EE),
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Upload Card
              Card(
                elevation: 5,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(30),
                  child: Column(
                    children: [
                      Icon(
                        Icons.auto_awesome,
                        size: 80,
                        color: Colors.green.withOpacity(0.7),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'AI Resume Analyzer',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Using GPT-4 AI for Advanced Analysis',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.green,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Supported: PDF, TXT, DOC, DOCX',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 30),
                      ElevatedButton.icon(
                        onPressed: _isUploading ? null : _pickFile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.withOpacity(0.1),
                          foregroundColor: Colors.green,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 30,
                            vertical: 15,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.file_upload),
                        label: const Text(
                          'Choose Resume File',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // AI Model Info
              Card(
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.psychology, color: Colors.green),
                          SizedBox(width: 10),
                          Text(
                            'GPT-4 AI Analysis',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Using OpenAI GPT-4 for advanced resume analysis:',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green, size: 16),
                          SizedBox(width: 8),
                          Expanded(child: Text('Job-specific tailored analysis')),
                        ],
                      ),
                      const SizedBox(height: 5),
                      const Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green, size: 16),
                          SizedBox(width: 8),
                          Expanded(child: Text('Detailed improvement suggestions')),
                        ],
                      ),
                      const SizedBox(height: 5),
                      const Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green, size: 16),
                          SizedBox(width: 8),
                          Expanded(child: Text('ATS compatibility checking')),
                        ],
                      ),
                      const SizedBox(height: 5),
                      const Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green, size: 16),
                          SizedBox(width: 8),
                          Expanded(child: Text('Keyword optimization')),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green.shade100),
                        ),
                        child:  Text(
                          'Note: Requires OpenAI API key for analysis',
                          style: TextStyle(
                            color: Colors.green.shade800,
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Job Description Input
              Card(
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.work, color: Colors.blue),
                          SizedBox(width: 10),
                          Text(
                            'Job Description (For Tailored Analysis)',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Paste the job description for AI to analyze your resume specifically for this role:',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 15),
                      TextField(
                        controller: _jobDescController,
                        maxLines: 6,
                        decoration: InputDecoration(
                          hintText: _getJobDescriptionHint(),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                        ),
                      ),
                      const SizedBox(height: 15),
                      if (_jobDescription.isEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Try these examples to see how analysis changes:',
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _buildExampleChip('Software Engineer', () {
                                  _loadExampleJobDescription('''
Software Engineer
Company: Tech Innovations Inc.

We are looking for a skilled Software Engineer to join our team.

Requirements:
- Bachelor's degree in Computer Science or related field
- 3+ years of experience in software development
- Proficiency in JavaScript/TypeScript and React
- Experience with Node.js and Express.js
- Knowledge of cloud platforms (AWS preferred)
- Familiarity with CI/CD pipelines and Docker
- Experience with Agile/Scrum methodologies
- Strong problem-solving and debugging skills
- Knowledge of database systems (SQL, MongoDB)
- Experience with testing frameworks (Jest, Mocha)

Responsibilities:
- Design, develop, and maintain scalable web applications
- Collaborate with cross-functional teams to define features
- Write clean, efficient, and maintainable code
- Participate in code reviews and provide constructive feedback
- Troubleshoot and debug applications
- Implement security and data protection measures
''');
                                }),
                                _buildExampleChip('Data Scientist', () {
                                  _loadExampleJobDescription('''
Data Scientist
Location: Remote | Full-time

Seeking a Data Scientist to analyze large datasets and build predictive models.

Requirements:
- Master's or PhD in Data Science, Statistics, Computer Science, or related field
- 2+ years of experience in data science or machine learning
- Proficiency in Python and data science libraries (Pandas, NumPy, Scikit-learn, TensorFlow, PyTorch)
- Experience with SQL and database management
- Knowledge of machine learning algorithms and statistical analysis
- Experience with data visualization tools (Tableau, Power BI, Matplotlib)
- Familiarity with big data technologies (Hadoop, Spark)
- Strong analytical and problem-solving skills
- Excellent communication and presentation skills

Responsibilities:
- Analyze complex datasets to extract insights
- Develop, train, and deploy machine learning models
- Create data visualizations and dashboards
- Collaborate with business teams to define requirements
- Present findings and recommendations to stakeholders
- Stay updated with latest data science trends and techniques
''');
                                }),
                                _buildExampleChip('Marketing Manager', () {
                                  _loadExampleJobDescription('''
Marketing Manager
Company: Growth Marketing Agency

Looking for an experienced Marketing Manager to lead our digital marketing campaigns.

Requirements:
- Bachelor's degree in Marketing, Business, or related field
- 5+ years of experience in digital marketing
- Proven track record in managing successful marketing campaigns
- Experience with SEO/SEM, social media marketing, and email marketing
- Strong analytical skills with experience in Google Analytics
- Excellent written and verbal communication skills
- Experience with marketing automation tools (HubSpot, Marketo)
- Budget management and ROI analysis experience
- Team management and leadership skills

Responsibilities:
- Develop and execute comprehensive marketing strategies
- Manage multi-channel marketing campaigns
- Analyze campaign performance and optimize for results
- Lead and mentor marketing team members
- Collaborate with sales and product teams
- Manage marketing budget and report on ROI
''');
                                }),
                                _buildExampleChip('Product Manager', () {
                                  _loadExampleJobDescription('''
Product Manager
Company: SaaS Startup

Seeking a Product Manager to drive product strategy and development.

Requirements:
- Bachelor's degree in Business, Computer Science, or related field
- 4+ years of product management experience
- Experience in Agile/Scrum methodologies
- Strong understanding of software development lifecycle
- Excellent analytical and problem-solving skills
- Experience with product analytics tools (Mixpanel, Amplitude)
- Strong communication and stakeholder management skills
- Experience writing user stories and product requirements
- Knowledge of UX/UI principles

Responsibilities:
- Define product vision and strategy
- Create and maintain product roadmap
- Gather and prioritize product requirements
- Work closely with engineering and design teams
- Conduct market research and competitive analysis
- Define and track key product metrics
''');
                                }),
                              ],
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Selected File Section
              if (_selectedFile != null) ...[
                Card(
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        _fileName?.endsWith('.pdf') ?? false
                            ? Icons.picture_as_pdf
                            : Icons.description,
                        color: Colors.green,
                      ),
                    ),
                    title: Text(
                      _fileName!,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    subtitle: Text(
                      '${(_selectedFile!.lengthSync() / 1024).toStringAsFixed(1)} KB • ${_fileName?.split('.').last.toUpperCase()}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.close, color: Colors.grey),
                      onPressed: _isUploading
                          ? null
                          : () {
                              setState(() {
                                _selectedFile = null;
                                _fileName = null;
                              });
                            },
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Upload Status
                if (_uploadStatus.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _uploadStatus.contains('Error')
                          ? Colors.red.shade50
                          : Colors.green.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _uploadStatus.contains('Error')
                            ? Colors.red.shade100
                            : Colors.green.withOpacity(0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        if (_isUploading)
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.green,
                            ),
                          )
                        else if (_uploadStatus.contains('Error'))
                          const Icon(Icons.error_outline, color: Colors.red, size: 20)
                        else
                          const Icon(Icons.info_outline, color: Colors.green, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _uploadStatus,
                            style: TextStyle(
                              color: _uploadStatus.contains('Error')
                                  ? Colors.red
                                  : Colors.green,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                if (_uploadStatus.isNotEmpty) const SizedBox(height: 20),

                // Analyze Button
                Column(
                  children: [
                    if (_jobDescription.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green.shade100),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle, color: Colors.green, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'GPT AI will analyze your resume specifically for this job',
                                style: TextStyle(
                                  color: Colors.green.shade800,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 15),
                    ElevatedButton(
                      onPressed: _isUploading ? null : _analyzeResume,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 56),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 3,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isUploading
                          ? const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(width: 12),
                                Text(
                                  'Analyzing with GPT AI...',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                                ),
                              ],
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.auto_awesome, size: 22),
                                const SizedBox(width: 12),
                                const Text(
                                  'Analyze with GPT AI',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 40),
              
              // Tips Section
              const Text(
                '📝 Tips for Best Results',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              const SizedBox(height: 15),
              ..._buildTips(),

              const SizedBox(height: 30),
              
              // How It Works
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '🤖 How GPT-4 AI Analysis Works',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildStep('1. GPT-4 reads your resume and job description'),
                      _buildStep('2. Extracts key requirements and qualifications'),
                      _buildStep('3. Compares your resume against job requirements'),
                      _buildStep('4. Identifies specific gaps and improvements'),
                      _buildStep('5. Provides tailored, actionable recommendations'),
                      _buildStep('6. Checks ATS compatibility and keyword optimization'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExampleChip(String title, VoidCallback onTap) {
    return ActionChip(
      label: Text(title),
      onPressed: onTap,
      backgroundColor: Colors.green.shade50,
      labelStyle: const TextStyle(color: Colors.green),
    );
  }

  Widget _buildStep(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.arrow_right, color: Colors.green, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: Colors.grey.shade700,
                fontSize: 14,
              ),
            ),
          ),
        ],
      )
    );
  }

  List<Widget> _buildTips() {
    final tips = [
      '✅ Always include the job description for tailored analysis',
      '✅ Different jobs will give completely different GPT-4 analysis',
      '✅ GPT-4 extracts specific keywords from the job description',
      '✅ Analysis changes based on industry and role requirements',
      '✅ Try different job descriptions to see how optimization changes',
      '✅ Save as PDF with selectable text for best results',
      '✅ Include quantifiable achievements in your resume',
      '✅ Use clear section headings and bullet points',
    ];

    return tips.map((tip) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.check_circle,
              color: Colors.green.shade600,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                tip,
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        )
      );
    }).toList();
  }

  String _getJobDescriptionHint() {
    return '''Paste the complete job description here...

Example format:
[Job Title]
[Company Name]
Requirements:
- Skill 1
- Skill 2
- Experience in...
Responsibilities:
- Task 1
- Task 2

The more detailed the job description, the better the GPT-4 analysis!''';
  }
}