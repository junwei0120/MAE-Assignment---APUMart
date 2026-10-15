import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';

class FullScreenView extends StatefulWidget {
  final List<String> imagePath;
  final int initialIndex;

  const FullScreenView({
    super.key,
    required this.imagePath,
    this.initialIndex = 0, 
  });

  @override
  State<FullScreenView> createState() => FullScreenViewState();
}

class FullScreenViewState extends State<FullScreenView> {

int _currentPage = 0;
late PageController _pageController;
double _dragOffset = 0;
// ignore: unused_field
bool _isDragging = false;

void _onVerticalDragUpdate(DragUpdateDetails details) {
  // Only allow dragging down
  if (details.delta.dy > 0 || _dragOffset > 0) {
    setState(() {
      _isDragging = true;
      _dragOffset += details.delta.dy;

      if (_dragOffset < 0) {
        _dragOffset = 0;
      }
    });
  }
}

void _onVerticalDragEnd(DragEndDetails details) {
  const dismissDistance = 250.0;

  if (_dragOffset > dismissDistance) {
    Navigator.pop(
      context,
      _currentPage,
    );
  } else {
    setState(() {
      _isDragging = false;
      _dragOffset = 0;
    });
  }
}

  void changeIndex(int page){
    setState(() {
      _currentPage = page;
    });
  }

  void _close() {
    Navigator.pop(
      context,
      _currentPage,
    );
  }

  ImageProvider _getImageProvider(String path) {
  if (path.startsWith('http://') ||
      path.startsWith('https://')) {
    return CachedNetworkImageProvider(path);
  }

  return FileImage(File(path));
}

  @override
  void initState() {
    super.initState();

    _currentPage = widget.initialIndex;

    _pageController = PageController(
      initialPage: widget.initialIndex,
    );
  }

   @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if(didPop)return;

        Navigator.pop(context,_currentPage);
      },
      child: Scaffold(
        
        extendBodyBehindAppBar: true,
        backgroundColor: Colors.transparent.withValues(
            alpha: (1 - (_dragOffset / 400)).clamp(0.0, 1.0),
          ),
      
        body: Stack(
          children: [
            Positioned.fill(
                child: Container(
                  color: Colors.transparent.withValues(
                    alpha: (1 - (_dragOffset / 400)).clamp(0.0, 1.0),
                  ),
                ),
              ),
            GestureDetector(
                onVerticalDragUpdate: _onVerticalDragUpdate,
                onVerticalDragEnd: _onVerticalDragEnd,
                child: Transform.translate(
                  offset: Offset(0, _dragOffset),
                  child: PhotoViewGallery.builder(
                    pageController: _pageController,
                    itemCount: widget.imagePath.length,
                    onPageChanged: changeIndex,
                    enableRotation: true,
                    scrollPhysics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    builder: (context, index) {
                      return PhotoViewGalleryPageOptions(
                        imageProvider: _getImageProvider(
                          widget.imagePath[index],
                        ),
                        initialScale: PhotoViewComputedScale.contained,
                        heroAttributes: PhotoViewHeroAttributes(
                          transitionOnUserGestures: true,
                          tag: widget.imagePath[index],
                        ),
                      );
                    },
                  ),
                ),
              ),
      
              SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  margin: const EdgeInsets.only(
                    top: 20,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius:
                        BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_currentPage + 1} / ${widget.imagePath.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ),
      
            SafeArea(
              child: Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: IconButton(
                    onPressed: _close,
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        // body: PageView.builder(
        //   itemCount: widget.imagePath.length,
        //   itemBuilder: (context, index) {
        //     return PhotoView(
        //       imageProvider: CachedNetworkImageProvider(widget.imagePath[index]),
        //       initialScale: PhotoViewComputedScale.contained * 1,
        //       heroAttributes: PhotoViewHeroAttributes(tag: widget.imagePath[index]),
        //     );
        //   },
        // ),
      ),
    );
  }
}
