// import 'package:supabase_flutter/supabase_flutter.dart';
// import 'package:uuid/uuid.dart';

// class SupabaseService {
//   final _supabase = Supabase.instance.client;
//   final _uuid = Uuid();
  
// // In SupabaseService class, update these methods:

// Future<Map<String, dynamic>> analyzeResume(String resumeText) async {
//   try {
//     // Clean the text - FIXED: Check length before slicing
//     final cleanText = resumeText.replaceAll('\u0000', ' ').trim();
//     final safeText = cleanText.substring(
//       0, 
//       cleanText.length < 5000 ? cleanText.length : 5000
//     );
    
//     final response = await _supabase.functions.invoke(
//       'analyze-resume',
//       body: {'resumeText': safeText}
//     );
    
//     return response.data['analysis'];
//   } catch (e) {
//     print('Supabase AI analysis error: $e');
//     return _localAnalysis(resumeText);
//   }
// }

// Future<Map<String, dynamic>> saveResume({
//   required String fileName,
//   required String text,
// }) async {
//   try {
//     final cleanText = text.replaceAll('\u0000', ' ').trim();
//     final safeText = cleanText.substring(
//       0, 
//       cleanText.length < 10000 ? cleanText.length : 10000
//     );
    
//     final response = await _supabase
//       .from('resumes')
//       .insert({
//         'id': _uuid.v4(),
//         'file_name': fileName,
//         'text_content': safeText,
//         'word_count': safeText.split(' ').length,
//       })
//       .select()
//       .single();
    
//     return response;
//   } catch (e) {
//     print('Save resume error: $e');
//     return {
//       'id': _uuid.v4(),
//       'file_name': fileName,
//       'text_content': text,
//       'word_count': text.split(' ').length,
//       'created_at': DateTime.now().toIso8601String(),
//     };
//   }
// }
  
  
//   // Method 3: Save analysis results to database - THIS WAS MISSING
//   Future<void> saveAnalysis({
//     required String resumeId,
//     required Map<String, dynamic> analysis,
//   }) async {
//     try {
//       await _supabase
//         .from('analyses')
//         .insert({
//           'id': _uuid.v4(),
//           'resume_id': resumeId,
//           'overall_score': analysis['overallScore']?.toDouble() ?? 0.0,
//           'ats_score': analysis['atsScore']?.toDouble() ?? 0.0,
//           'keyword_score': analysis['keywordScore']?.toDouble() ?? 0.0,
//           'content_score': analysis['contentScore']?.toDouble() ?? 0.0,
//           'strengths': List<String>.from(analysis['strengths'] ?? []),
//           'improvements': List<String>.from(analysis['improvements'] ?? []),
//           'suggestions': List<String>.from(analysis['suggestions'] ?? []),
//           'missing_keywords': List<String>.from(analysis['missingKeywords'] ?? []),
//           'is_ai_analyzed': analysis['isAI'] ?? false,
//         });
//     } catch (e) {
//       print('Save analysis error: $e');
//     }
//   }
  
//   // Method 4: Get resume history
//   Future<List<Map<String, dynamic>>> getResumeHistory() async {
//     try {
//       final response = await _supabase
//         .from('resumes')
//         .select('''
//           *,
//           analyses (
//             overall_score,
//             ats_score,
//             created_at
//           )
//         ''')
//         .order('created_at', ascending: false);
      
//       return List<Map<String, dynamic>>.from(response);
//     } catch (e) {
//       print('Get history error: $e');
//       return [];
//     }
//   }
  
//   // Method 5: Local fallback analysis
//   Map<String, dynamic> _localAnalysis(String text) {
//     final wordCount = text.split(' ').length;
//     final hasNumbers = RegExp(r'\d+%|\$\d+').hasMatch(text);
//     final hasActionVerbs = RegExp(r'(achieved|managed|created|improved|increased|led)').hasMatch(text.toLowerCase());
    
//     return {
//       'overallScore': (wordCount > 200 ? 75.0 : 65.0),
//       'atsScore': hasNumbers ? 80.0 : 65.0,
//       'keywordScore': hasActionVerbs ? 75.0 : 60.0,
//       'contentScore': 70.0,
//       'strengths': [
//         'Resume uploaded successfully',
//         wordCount > 200 ? 'Good content length' : 'Concise writing',
//         hasActionVerbs ? 'Action verbs detected' : 'Clear communication',
//       ],
//       'improvements': [
//         if (!hasNumbers) 'Add numbers and percentages to quantify achievements',
//         if (wordCount < 150) 'Consider adding more detail',
//         'Tailor keywords to job description',
//       ],
//       'suggestions': [
//         'Keep resume to 1-2 pages maximum',
//         'Use bullet points for readability',
//         'Include both technical and soft skills',
//       ],
//       'missingKeywords': ['leadership', 'problem solving', 'teamwork'],
//       'isAI': false,
//     };
//   }
// }