import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import '../../core/theme.dart';

class JuzReaderScreen extends StatefulWidget {
  final int juzNumber;
  const JuzReaderScreen({super.key, required this.juzNumber});

  @override
  State<JuzReaderScreen> createState() => _JuzReaderState();
}

class _JuzReaderState extends State<JuzReaderScreen> {
  final PageController _pageController = PageController();
  bool _isDownloading = false;

  static const List<int> juzPageCounts = [
    21, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 19, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 24, 26
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _downloadJuz(int pageCount) async {
    if (_isDownloading) return;
    
    setState(() {
      _isDownloading = true;
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Downloading Para ${widget.juzNumber} for offline reading...'),
        duration: const Duration(seconds: 2),
      ),
    );

    try {
      for (int i = 1; i <= pageCount; i++) {
        final imageUrl = 'https://sachal2508.github.io/AL-Quran-App-Quran-Images/quran_15line/juz_${widget.juzNumber}/page_$i.jpg';
        await DefaultCacheManager().downloadFile(imageUrl);
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Para ${widget.juzNumber} downloaded successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to download some pages: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDownloading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pageCount = widget.juzNumber >= 1 && widget.juzNumber <= 30
        ? juzPageCounts[widget.juzNumber - 1]
        : 20;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.pop()),
        title: Text('Para ${widget.juzNumber}'),
        actions: [
          if (_isDownloading)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.gold),
                ),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.download_rounded),
              tooltip: 'Download Offline',
              onPressed: () => _downloadJuz(pageCount),
            ),
        ],
      ),
      body: PageView.builder(
        controller: _pageController,
        reverse: true, // RTL scrolling
        itemCount: pageCount,
        itemBuilder: (context, index) {
          final pageNum = index + 1;
          final imageUrl = 'https://sachal2508.github.io/AL-Quran-App-Quran-Images/quran_15line/juz_${widget.juzNumber}/page_$pageNum.jpg';

          return InteractiveViewer(
            child: CachedNetworkImage(
              imageUrl: imageUrl,
              fit: BoxFit.contain,
              placeholder: (context, url) => const Center(
                child: CircularProgressIndicator(color: AppTheme.gold),
              ),
              errorWidget: (context, url, error) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.broken_image_rounded, size: 48, color: Colors.grey),
                    const SizedBox(height: 16),
                    Text('Failed to load page $pageNum'),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
