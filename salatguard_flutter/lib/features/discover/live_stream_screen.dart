import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../../data/repositories/content_repository.dart';
import '../../services/ad_service.dart';

class LiveStreamScreen extends StatefulWidget {
  final ContentItem item;

  const LiveStreamScreen({super.key, required this.item});

  @override
  State<LiveStreamScreen> createState() => _LiveStreamScreenState();
}

class _LiveStreamScreenState extends State<LiveStreamScreen> {
  late VideoPlayerController _controller;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.item.url))
      ..initialize().then((_) {
        setState(() {});
        _controller.play();
      }).catchError((e) {
        setState(() => _isError = true);
        debugPrint('Video error: $e');
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.item.title)),
      body: Column(
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Container(
              color: Colors.black,
              child: _isError
                  ? const Center(child: Text('Stream failed to load', style: TextStyle(color: Colors.white)))
                  : _controller.value.isInitialized
                      ? Stack(
                          alignment: Alignment.bottomCenter,
                          children: [
                            VideoPlayer(_controller),
                            VideoProgressIndicator(_controller, allowScrubbing: true),
                            Center(
                              child: IconButton(
                                icon: Icon(
                                  _controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
                                  color: Colors.white,
                                  size: 48,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _controller.value.isPlaying ? _controller.pause() : _controller.play();
                                  });
                                },
                              ),
                            )
                          ],
                        )
                      : const Center(child: CircularProgressIndicator(color: Colors.white)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              widget.item.subtitle,
              style: const TextStyle(fontSize: 16),
            ),
          ),
          const Spacer(),
          const BannerAdWidget(),
        ],
      ),
    );
  }
}
