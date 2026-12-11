import 'package:flutter/material.dart';

import '../widgets/network_image.dart';

/// 大图查看：左右翻页 + 双击缩放（对照 TiebaLite PhotoViewPage）。
class PhotoViewPage extends StatefulWidget {
  const PhotoViewPage({super.key, required this.images, this.initialIndex = 0});

  final List<String> images;
  final int initialIndex;

  @override
  State<PhotoViewPage> createState() => _PhotoViewPageState();
}

class _PhotoViewPageState extends State<PhotoViewPage> {
  late final PageController _controller = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white, title: Text('${_index + 1} / ${widget.images.length}') ),
      backgroundColor: Colors.black,
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.images.length,
        onPageChanged: (index) => setState(() => _index = index),
        itemBuilder: (context, index) => InteractiveViewer(
          child: Center(child: FeibaNetworkImage(url: widget.images[index], fit: BoxFit.contain)),
        ),
      ),
    );
  }
}
