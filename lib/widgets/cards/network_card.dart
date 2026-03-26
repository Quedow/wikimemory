import "package:flutter/material.dart";

class NetworkCard extends StatelessWidget {
  final String error;

  const NetworkCard({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFFFFF2E6), borderRadius: BorderRadius.circular(22)),
      child: Row(
        children: <Widget>[
          const Icon(Icons.wifi_off_rounded, color: Color(0xFF9A3412)),
          const SizedBox(width: 12),
          Expanded(child: Text(error, style: const TextStyle(color: Color(0xFF7C2D12), height: 1.4))),
        ],
      ),
    );
  }
}
