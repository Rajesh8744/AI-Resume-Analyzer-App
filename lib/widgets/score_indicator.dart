import 'package:flutter/material.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:ai_resume_analyzer/utils/constants.dart';

class ScoreIndicator extends StatelessWidget {
  final double score;
  final double size;

  const ScoreIndicator({
    super.key,
    required this.score,
    this.size = 150,
  });

  @override
  Widget build(BuildContext context) {
    return CircularPercentIndicator(
      radius: size / 2,
      lineWidth: 15.0,
      percent: score / 100,
      center: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${score.round()}%',
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            _getScoreLabel(score),
            style: TextStyle(
              fontSize: 14,
              color: _getScoreColor(score),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
      backgroundColor: Colors.grey.shade200,
      progressColor: _getScoreColor(score),
      circularStrokeCap: CircularStrokeCap.round,
      animation: true,
      animationDuration: 1500,
    );
  }

  Color _getScoreColor(double score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }

  String _getScoreLabel(double score) {
    if (score >= 80) return 'Excellent';
    if (score >= 70) return 'Good';
    if (score >= 60) return 'Fair';
    return 'Needs Work';
  }
}