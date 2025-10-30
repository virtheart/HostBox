import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../service_detail_controller.dart';
import 'provider_section_widget.dart';
import 'build_type_section_widget.dart';

/// General Tab 主组件
class GeneralTabWidget extends GetView<ServiceDetailController> {
  const GeneralTabWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Provider 配置部分
          const ProviderSectionWidget(),
          const SizedBox(height: 20),
          
          // Build Type 配置部分
          const BuildTypeSectionWidget(),
        ],
      ),
    );
  }
}

