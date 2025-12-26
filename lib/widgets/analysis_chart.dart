import 'package:flutter/material.dart';

class AnalysisChart extends StatelessWidget {
  final Map<String, double> scores;
  final bool isJobSpecific;

  const AnalysisChart({
    super.key,
    required this.scores,
    this.isJobSpecific = false,
  });

  @override
  Widget build(BuildContext context) {
    final entries = scores.entries.toList();
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isJobSpecific ? Icons.work : Icons.analytics,
                  color: isJobSpecific ? Colors.blue : Colors.purple,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  isJobSpecific ? 'Job-Specific Scores' : 'Resume Scores',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              isJobSpecific 
                ? 'How your resume measures up for this specific job'
                : 'General resume quality scores',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 16),
            ...entries.map((entry) => _buildBar(context, entry.key, entry.value)),
          ],
        ),
      ),
    );
  }

  Widget _buildBar(BuildContext context, String label, double score) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              Row(
                children: [
                  Text(
                    '${score.round()}%',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _getScoreColor(score),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Icon(
                    _getScoreIcon(score),
                    size: 16,
                    color: _getScoreColor(score),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Stack(
            children: [
              Container(
                height: 10,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              Container(
                height: 10,
                width: (score / 100) * (MediaQuery.of(context).size.width - 100),
                decoration: BoxDecoration(
                  color: _getScoreColor(score),
                  borderRadius: BorderRadius.circular(5),
                  gradient: LinearGradient(
                    colors: [
                      _getScoreColor(score),
                      _getScoreColor(score).withOpacity(0.8),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _getScoreDescription(label, score),
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 12,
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

  IconData _getScoreIcon(double score) {
    if (score >= 80) return Icons.check_circle;
    if (score >= 60) return Icons.info;
    return Icons.warning;
  }

  String _getScoreDescription(String label, double score) {
    if (score >= 80) {
      return 'Excellent ${label.toLowerCase()}';
    } else if (score >= 60) {
      return 'Good ${label.toLowerCase()}';
    } else {
      return 'Needs improvement in ${label.toLowerCase()}';
    }
  }
}