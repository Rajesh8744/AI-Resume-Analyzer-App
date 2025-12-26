import 'package:flutter/material.dart';
import 'package:ai_resume_analyzer/utils/constants.dart';

class ResumeCard extends StatelessWidget {
  final Map<String, dynamic> resume;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const ResumeCard({
    super.key,
    required this.resume,
    this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final fileName = resume['fileName'] ?? 'Unknown File';
    final uploadedAt = resume['uploadedAt'];
    final score = resume['analysisResult']?['overallScore'] ?? 0.0;
    
    DateTime? uploadDate;
    if (uploadedAt is String) {
      uploadDate = DateTime.tryParse(uploadedAt);
    } else if (uploadedAt is DateTime) {
      uploadDate = uploadedAt;
    }
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Score Circle
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _getScoreColor(score),
                ),
                child: Center(
                  child: Text(
                    '${score.round()}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              
              const SizedBox(width: 16),
              
              // File Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fileName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    
                    const SizedBox(height: 4),
                    
                    if (uploadDate != null)
                      Text(
                        'Uploaded: ${_formatDate(uploadDate)}',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    
                    // Skills Preview
                    if (resume['parsedData']?['skills'] != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: (resume['parsedData']['skills'] as List)
                              .take(3)
                              .map((skill) => Chip(
                                    label: Text(
                                      skill.toString(),
                                      style: const TextStyle(fontSize: 10),
                                    ),
                                    padding: EdgeInsets.zero,
                                    visualDensity: VisualDensity.compact,
                                  ))
                              .toList(),
                        ),
                      ),
                  ],
                ),
              ),
              
              // Actions
              if (onDelete != null)
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.grey),
                  onPressed: onDelete,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getScoreColor(double score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else if (difference.inDays < 30) {
      return '${(difference.inDays / 7).floor()} weeks ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}