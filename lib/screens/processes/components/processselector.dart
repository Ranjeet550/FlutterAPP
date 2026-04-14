import 'package:flutter/material.dart';

class ProcessSelector extends StatelessWidget {
  final String? selectedProcessName;
  final VoidCallback onTap;
  final bool isMobile;

  const ProcessSelector({
    Key? key,
    required this.selectedProcessName,
    required this.onTap,
    required this.isMobile,
  }) : super(key: key);

  IconData _getProcessIcon(String processName) {
    final name = processName.toLowerCase();
    if (name.contains('ctp')) return Icons.print;
    if (name.contains('offset')) return Icons.format_paint;
    if (name.contains('digital')) return Icons.computer;
    if (name.contains('cutting')) return Icons.cut;
    if (name.contains('filling')) return Icons.inventory_2;
    if (name.contains('envelope')) return Icons.mail;
    if (name.contains('printing')) return Icons.print;
    return Icons.settings_suggest;
  }

  Color _getProcessColor(String processName) {
    final name = processName.toLowerCase();
    if (name.contains('ctp')) return Colors.purple.shade400;
    if (name.contains('offset')) return Colors.orange.shade400;
    if (name.contains('digital')) return Colors.blue.shade400;
    if (name.contains('cutting')) return Colors.red.shade400;
    if (name.contains('filling')) return Colors.green.shade400;
    if (name.contains('envelope')) return Colors.pink.shade400;
    if (name.contains('printing')) return Colors.indigo.shade400;
    return Colors.teal.shade400;
  }

  @override
  Widget build(BuildContext context) {
    final hasProcess = selectedProcessName != null;
    final processColor = hasProcess ? _getProcessColor(selectedProcessName!) : Colors.grey;
    final processIcon = hasProcess ? _getProcessIcon(selectedProcessName!) : Icons.settings_suggest;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: isMobile ? 40 : 44,
        decoration: BoxDecoration(
          border: Border.all(color: processColor, width: 2),
          borderRadius: BorderRadius.circular(8),
          color: processColor.withOpacity(0.1),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(
                processIcon,
                size: isMobile ? 18 : 20,
                color: processColor,
              ),
              SizedBox(width: isMobile ? 6 : 8),
              Expanded(
                child: Text(
                  selectedProcessName ?? 'Select Process',
                  style: TextStyle(
                    fontSize: isMobile ? 13 : 14,
                    fontWeight: FontWeight.w500,
                    color: hasProcess ? Colors.black : Colors.grey,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(
                Icons.arrow_drop_down,
                size: isMobile ? 20 : 24,
                color: processColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
