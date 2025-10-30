import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../config/app_colors.dart';
import '../service_detail_controller.dart';

class MonitoringTabWidget extends GetView<ServiceDetailController> {
  const MonitoringTabWidget({super.key});

  @override
  Widget build(BuildContext context) {
    // 开始监控数据轮询
    controller.startMonitoringPolling();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      child: Obx(() {
        if (controller.isMonitoringLoading.value && controller.monitoringData.value == null) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(48),
              child: CircularProgressIndicator(),
            ),
          );
        }

        final data = controller.monitoringData.value;
        if (data == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(48),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 48,
                    color: AppColors.textSecondary.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'monitoring_no_data'.tr,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Column(
          children: [
            // 页面标题和描述
            _buildHeader(),
            const SizedBox(height: 16),

            // CPU Usage 和 Memory Usage
            Row(
              children: [
                Expanded(
                  child: _buildCpuCard(data),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMemoryCard(data),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Block I/O 和 Network I/O
            Row(
              children: [
                Expanded(
                  child: _buildBlockIOCard(data),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildNetworkIOCard(data),
                ),
              ],
            ),
          ],
        );
      }),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'monitoring_title'.tr,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'monitoring_subtitle'.tr,
          style: TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }

  Widget _buildCpuCard(Map<String, dynamic> data) {
    final cpuList = data['cpu'] as List<dynamic>? ?? [];
    final latestCpu = cpuList.isNotEmpty ? cpuList.last : null;
    final cpuValue = latestCpu != null ? latestCpu['value'] as String? ?? '0%' : '0%';

    return _buildMetricCard(
      title: 'CPU Usage',
      value: 'Used: $cpuValue',
      data: cpuList,
      valueExtractor: (item) {
        final value = item['value'] as String;
        return double.tryParse(value.replaceAll('%', '')) ?? 0;
      },
      color: AppColors.cyan,
      maxY: 100,
      unit: '%',
    );
  }

  Widget _buildMemoryCard(Map<String, dynamic> data) {
    final memoryList = data['memory'] as List<dynamic>? ?? [];
    final latestMemory = memoryList.isNotEmpty ? memoryList.last : null;
    
    String usedText = 'N/A';
    String limitText = 'N/A';
    double percentage = 0;
    
    if (latestMemory != null) {
      final value = latestMemory['value'] as Map<String, dynamic>?;
      if (value != null) {
        usedText = value['used'] as String? ?? 'N/A';
        limitText = value['total'] as String? ?? 'N/A';
        
        // 计算百分比用于图表
        final usedMB = _parseMemoryToMB(usedText);
        final totalMB = _parseMemoryToMB(limitText);
        if (totalMB > 0) {
          percentage = (usedMB / totalMB) * 100;
        }
      }
    }

    return _buildMetricCard(
      title: 'Memory Usage',
      value: 'Used: $usedText / Limit: $limitText',
      data: memoryList,
      valueExtractor: (item) {
        final value = item['value'] as Map<String, dynamic>?;
        if (value != null) {
          final used = value['used'] as String? ?? '0';
          final total = value['total'] as String? ?? '0';
          final usedMB = _parseMemoryToMB(used);
          final totalMB = _parseMemoryToMB(total);
          if (totalMB > 0) {
            return (usedMB / totalMB) * 100;
          }
        }
        return 0;
      },
      color: AppColors.purple,
      maxY: 100,
      unit: '%',
      showProgressBar: true,
      progressValue: percentage,
      progressMax: 100,
    );
  }

  Widget _buildBlockIOCard(Map<String, dynamic> data) {
    final blockList = data['block'] as List<dynamic>? ?? [];
    final latestBlock = blockList.isNotEmpty ? blockList.last : null;
    
    String readText = '0B';
    String writeText = '0B';
    
    if (latestBlock != null) {
      final value = latestBlock['value'] as Map<String, dynamic>?;
      if (value != null) {
        readText = value['readMb'] as String? ?? '0B';
        writeText = value['writeMb'] as String? ?? '0B';
      }
    }

    return _buildDualLineCard(
      title: 'Block I/O',
      subtitle: 'Read: $readText / Write: $writeText',
      data: blockList,
      valueExtractor1: (item) {
        final value = item['value'] as Map<String, dynamic>?;
        final read = value?['readMb'] as String? ?? '0B';
        return _parseMemoryToMB(read);
      },
      valueExtractor2: (item) {
        final value = item['value'] as Map<String, dynamic>?;
        final write = value?['writeMb'] as String? ?? '0B';
        return _parseMemoryToMB(write);
      },
      color1: AppColors.geekblue,
      color2: AppColors.green,
      label1: 'Read Mb',
      label2: 'Write Mb',
    );
  }

  Widget _buildNetworkIOCard(Map<String, dynamic> data) {
    final networkList = data['network'] as List<dynamic>? ?? [];
    final latestNetwork = networkList.isNotEmpty ? networkList.last : null;
    
    String inputText = '0MB';
    String outputText = '0MB';
    
    if (latestNetwork != null) {
      final value = latestNetwork['value'] as Map<String, dynamic>?;
      if (value != null) {
        inputText = value['inputMb'] as String? ?? '0MB';
        outputText = value['outputMb'] as String? ?? '0MB';
      }
    }

    return _buildDualLineCard(
      title: 'Network I/O',
      subtitle: 'In MB: $inputText / Out MB: $outputText',
      data: networkList,
      valueExtractor1: (item) {
        final value = item['value'] as Map<String, dynamic>?;
        final input = value?['inputMb'] as String? ?? '0MB';
        return _parseMemoryToMB(input);
      },
      valueExtractor2: (item) {
        final value = item['value'] as Map<String, dynamic>?;
        final output = value?['outputMb'] as String? ?? '0MB';
        return _parseMemoryToMB(output);
      },
      color1: AppColors.geekblue,
      color2: AppColors.green,
      label1: 'In MB',
      label2: 'Out MB',
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required List<dynamic> data,
    required double Function(dynamic) valueExtractor,
    required Color color,
    required double maxY,
    required String unit,
    bool showProgressBar = false,
    double progressValue = 0,
    double progressMax = 100,
  }) {
    // 提取最近的数据点（最多显示20个）
    final spots = <FlSpot>[];
    final dataToShow = data.length > 20 ? data.sublist(data.length - 20) : data;
    
    for (int i = 0; i < dataToShow.length; i++) {
      final val = valueExtractor(dataToShow[i]);
      spots.add(FlSpot(i.toDouble(), val));
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.textSecondary.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary.withValues(alpha: 0.7),
            ),
          ),
          if (showProgressBar) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progressMax > 0 ? progressValue / progressMax : 0,
                backgroundColor: AppColors.textSecondary.withValues(alpha: 0.1),
                valueColor: AlwaysStoppedAnimation<Color>(color),
                minHeight: 6,
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 120,
            child: spots.isEmpty
                ? Center(
                    child: Text(
                      'monitoring_no_data_points'.tr,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary.withValues(alpha: 0.5),
                      ),
                    ),
                  )
                : LineChart(
                    LineChartData(
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: true,
                        horizontalInterval: maxY / 4,
                        getDrawingHorizontalLine: (value) {
                          return FlLine(
                            color: AppColors.textSecondary.withValues(alpha: 0.1),
                            strokeWidth: 1,
                            dashArray: [5, 5],
                          );
                        },
                        getDrawingVerticalLine: (value) {
                          return FlLine(
                            color: AppColors.textSecondary.withValues(alpha: 0.1),
                            strokeWidth: 1,
                            dashArray: [5, 5],
                          );
                        },
                      ),
                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 35,
                            getTitlesWidget: (value, meta) {
                              return Text(
                                value.toInt().toString(),
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textSecondary.withValues(alpha: 0.6),
                                ),
                              );
                            },
                          ),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              return const SizedBox.shrink();
                            },
                          ),
                          axisNameWidget: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '← usage',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.textSecondary.withValues(alpha: 0.6),
                              ),
                            ),
                          ),
                          axisNameSize: 20,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      minX: 0,
                      maxX: spots.isNotEmpty ? (spots.length - 1).toDouble() : 10,
                      minY: 0,
                      maxY: maxY,
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: false,
                          color: color,
                          barWidth: 2,
                          isStrokeCapRound: true,
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            color: color.withValues(alpha: 0.1),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildDualLineCard({
    required String title,
    required String subtitle,
    required List<dynamic> data,
    required double Function(dynamic) valueExtractor1,
    required double Function(dynamic) valueExtractor2,
    required Color color1,
    required Color color2,
    required String label1,
    required String label2,
  }) {
    // 提取最近的数据点（最多显示20个）
    final spots1 = <FlSpot>[];
    final spots2 = <FlSpot>[];
    final dataToShow = data.length > 20 ? data.sublist(data.length - 20) : data;
    
    double maxY = 1;
    
    for (int i = 0; i < dataToShow.length; i++) {
      final val1 = valueExtractor1(dataToShow[i]);
      final val2 = valueExtractor2(dataToShow[i]);
      spots1.add(FlSpot(i.toDouble(), val1));
      spots2.add(FlSpot(i.toDouble(), val2));
      
      if (val1 > maxY) maxY = val1;
      if (val2 > maxY) maxY = val2;
    }
    
    // 确保 maxY 至少为 1
    if (maxY < 1) maxY = 1;
    // 向上取整到下一个整数
    maxY = maxY.ceilToDouble();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.textSecondary.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 120,
            child: spots1.isEmpty && spots2.isEmpty
                ? Center(
                    child: Text(
                      'monitoring_no_data_points'.tr,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary.withValues(alpha: 0.5),
                      ),
                    ),
                  )
                : LineChart(
                    LineChartData(
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: true,
                        getDrawingHorizontalLine: (value) {
                          return FlLine(
                            color: AppColors.textSecondary.withValues(alpha: 0.1),
                            strokeWidth: 1,
                            dashArray: [5, 5],
                          );
                        },
                        getDrawingVerticalLine: (value) {
                          return FlLine(
                            color: AppColors.textSecondary.withValues(alpha: 0.1),
                            strokeWidth: 1,
                            dashArray: [5, 5],
                          );
                        },
                      ),
                      titlesData: FlTitlesData(
                        leftTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              return const SizedBox.shrink();
                            },
                          ),
                          axisNameWidget: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: color1,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  label1,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textSecondary.withValues(alpha: 0.6),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: color2,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  label2,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textSecondary.withValues(alpha: 0.6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          axisNameSize: 20,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      minX: 0,
                      maxX: spots1.isNotEmpty ? (spots1.length - 1).toDouble() : 10,
                      minY: 0,
                      maxY: maxY,
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots1,
                          isCurved: false,
                          color: color1,
                          barWidth: 2,
                          isStrokeCapRound: true,
                          dotData: const FlDotData(show: false),
                        ),
                        LineChartBarData(
                          spots: spots2,
                          isCurved: false,
                          color: color2,
                          barWidth: 2,
                          isStrokeCapRound: true,
                          dotData: const FlDotData(show: false),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  /// 解析内存字符串为 MB
  double _parseMemoryToMB(String memStr) {
    final str = memStr.trim().toLowerCase();
    final numMatch = RegExp(r'[\d.]+').firstMatch(str);
    if (numMatch == null) return 0;
    
    final num = double.tryParse(numMatch.group(0)!) ?? 0;
    
    if (str.contains('gib') || str.contains('gb')) {
      return num * 1024;
    } else if (str.contains('mib') || str.contains('mb')) {
      return num;
    } else if (str.contains('kib') || str.contains('kb')) {
      return num / 1024;
    } else if (str.contains('b') && !str.contains('mb') && !str.contains('gb')) {
      return num / (1024 * 1024);
    }
    
    return num;
  }
}

