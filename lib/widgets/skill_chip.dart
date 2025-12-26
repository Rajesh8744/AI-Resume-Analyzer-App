import 'package:flutter/material.dart';

class SkillChip extends StatelessWidget {
  final String skill;
  final bool isHighlighted;
  final VoidCallback? onTap;

  const SkillChip({
    super.key,
    required this.skill,
    this.isHighlighted = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isHighlighted
              ? Colors.blue.shade100
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isHighlighted
                ? Colors.blue.shade300
                : Colors.grey.shade300,
            width: 1,
          ),
        ),
        child: Text(
          skill,
          style: TextStyle(
            color: isHighlighted
                ? Colors.blue.shade800
                : Colors.grey.shade800,
            fontWeight: isHighlighted
                ? FontWeight.bold
                : FontWeight.normal,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}