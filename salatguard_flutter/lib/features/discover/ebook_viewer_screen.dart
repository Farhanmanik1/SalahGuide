import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import '../../data/repositories/content_repository.dart';
import '../../services/ad_service.dart';

class EbookViewerScreen extends StatelessWidget {
  final ContentItem item;

  const EbookViewerScreen({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(item.title)),
      body: Column(
        children: [
          Expanded(
            child: SfPdfViewer.network(
              item.url,
              canShowScrollHead: false,
              canShowScrollStatus: false,
            ),
          ),
          const BannerAdWidget(),
        ],
      ),
    );
  }
}
