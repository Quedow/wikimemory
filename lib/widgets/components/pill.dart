import "package:flutter/material.dart";

class Pill extends StatelessWidget {
  final String label;

  const Pill({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: const Color(0xFFF1E9DB), borderRadius: BorderRadius.circular(999)),
      child: Text(label, style: const TextStyle(color: Color(0xFF154360), fontWeight: FontWeight.w700)),
    );
  }
}
