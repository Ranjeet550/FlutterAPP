import 'package:flutter/material.dart';

class ProcessTrain extends StatelessWidget {
  final List<dynamic> processTrainData;
  final String? selectedLot;
  final bool isMobile;
  final Function(String) getProcessIcon;
  final Function(dynamic) getProcessTrainColor;

  const ProcessTrain({
    Key? key,
    required this.processTrainData,
    required this.selectedLot,
    required this.isMobile,
    required this.getProcessIcon,
    required this.getProcessTrainColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (selectedLot == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Process Train for Lot $selectedLot',
          style: TextStyle(
            fontSize: isMobile ? 16 : 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: isMobile ? 8 : 12),
        if (processTrainData.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: processTrainData.map<Widget>((process) {
                final cardColor = getProcessTrainColor(process);
                final processName = process['processName']?.toString() ?? 'Process';
                final processIcon = getProcessIcon(processName);
                final isActive = process['wipCount'] != 0 || process['wipTotalQuantity'] != 0;

                return Container(
                  width: isMobile ? 180 : 200,
                  margin: EdgeInsets.symmetric(
                    horizontal: isMobile ? 4 : 6,
                    vertical: isMobile ? 4 : 6,
                  ),
                  padding: EdgeInsets.all(isMobile ? 8 : 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isActive ? Colors.blue : Colors.grey.shade300,
                      width: isActive ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Icon(
                            processIcon,
                            size: isMobile ? 14 : 16,
                            color: isActive ? Colors.blue : Colors.grey.shade600,
                          ),
                          SizedBox(width: isMobile ? 4 : 6),
                          Expanded(
                            child: Text(
                              processName.split(' ').take(2).join(' '),
                              style: TextStyle(
                                fontSize: isMobile ? 12 : 13,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isActive)
                            Container(
                              width: isMobile ? 6 : 8,
                              height: isMobile ? 6 : 8,
                              decoration: BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: isMobile ? 6 : 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isMobile ? 3 : 6,
                                    vertical: isMobile ? 1 : 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.shade200,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  child: Text(
                                    'Pending',
                                    style: TextStyle(
                                      fontSize: isMobile ? 8 : 9,
                                      color: Colors.orange.shade900,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                SizedBox(height: isMobile ? 2 : 3),
                                Text(
                                  '${process['remainingCatchNo'] ?? 0}/${process['remainingQuantity'] ?? 0}',
                                  style: TextStyle(
                                    fontSize: isMobile ? 11 : 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isMobile ? 3 : 6,
                                    vertical: isMobile ? 1 : 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade200,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  child: Text(
                                    'WIP',
                                    style: TextStyle(
                                      fontSize: isMobile ? 8 : 9,
                                      color: Colors.blue.shade900,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                SizedBox(height: isMobile ? 2 : 3),
                                Text(
                                  '${process['wipCount'] ?? 0}/${process['wipTotalQuantity'] ?? 0}',
                                  style: TextStyle(
                                    fontSize: isMobile ? 11 : 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isMobile ? 3 : 6,
                                    vertical: isMobile ? 1 : 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.green.shade200,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  child: Text(
                                    'Done',
                                    style: TextStyle(
                                      fontSize: isMobile ? 8 : 9,
                                      color: Colors.green.shade900,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                SizedBox(height: isMobile ? 2 : 3),
                                Text(
                                  '${process['completedCount'] ?? 0}/${process['completedTotalQuantity'] ?? 0}',
                                  style: TextStyle(
                                    fontSize: isMobile ? 11 : 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          )
        else
          Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Loading process train data...',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: isMobile ? 14 : 16,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
