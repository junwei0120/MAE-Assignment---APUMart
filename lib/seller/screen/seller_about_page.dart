import 'dart:io';
import 'dart:ui';

import 'package:apumart/components/toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class SellerAboutPage extends StatefulWidget {
  const SellerAboutPage({super.key});

  @override
  State<SellerAboutPage> createState() => _SellerAboutPageState();
}

class _SellerAboutPageState extends State<SellerAboutPage> {

  bool _isClearingCache = false;

  Future<void> _clearCache() async {
    if (_isClearingCache) return;

    setState(() {
      _isClearingCache = true;
    });

    try {
      final cacheDirectory = await getTemporaryDirectory();

      // calculate current cache size
      final cacheSize = await _getDirectorySize(
        cacheDirectory,
      );

      // delete cache
      if (await cacheDirectory.exists()) {
        await for (final entity in cacheDirectory.list(
          recursive: false,
          followLinks: false,
        )) {
          try {
            await entity.delete(
              recursive: true,
            );
          } catch (_) {
            // Ignore files that cannot be deleted
          }
        }
      }

      if (!mounted) return;

      final sizeText = _formatFileSize(cacheSize);

      Toast.showSuccess("${cacheSize > 0 ? 'Cache cleared successfully\n$sizeText cleared' : 'Cache is already empty'} ", context, Icon(Icons.done));
    
    } catch (e) {
      if (!mounted) return;
     
      Toast.showSuccess("Failed to clear cache", context, Icon(Icons.error));
    
    } finally {
      if (mounted) {
        setState(() {
          _isClearingCache = false;
        });
      }
    }
  }

    // caculate size
    Future<int> _getDirectorySize(Directory directory) async {
    int totalSize = 0;

    if (!await directory.exists()) {
      return 0;
    }

    await for (final entity in directory.list(
      recursive: true,
      followLinks: false,
    )) {
      if (entity is File) {
        try {
          totalSize += await entity.length();
        } catch (_) {
          // Ignore files that cannot be accessed
        }
      }
    }

    return totalSize;
  }


  // size format
  String _formatFileSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    }

    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }

    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }







  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(onPressed: (){
          Navigator.pop(context);
        }, icon: Icon(Icons.arrow_back_ios_new)),
        backgroundColor: const Color.fromARGB(0, 0, 0, 0),
        foregroundColor: theme.primary,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 75,
        title: Text("About"),
        centerTitle: true,
        systemOverlayStyle: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 50.0, sigmaY: 50.0),
            child: Container(
              decoration: BoxDecoration(
                color: theme.surface.withValues(alpha: 0),
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),

      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: SingleChildScrollView(
            child: Column(
              children: [

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Column(
                      children: [
                        const SizedBox(height: 30),
                        Image.asset('assets/intro_icon.png', width: 200),
                        const SizedBox(height: 15),
                        Text("v1.6.2"),
                      ],
                    ),
                  ],
                ),
            
                const SizedBox(height: 60),
            
                Container(
                  decoration: BoxDecoration(
                    color: theme.onPrimary,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.grey.withValues(alpha: 0.15),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12.withValues(alpha: 0.12),
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: SizedBox(
                      width: double.infinity,
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          splashColor: Colors.black.withValues(alpha: 0.08),
                          highlightColor: Colors.black.withValues(alpha: 0.06),
                          onTap: _clearCache,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8,vertical: 12),
                            child: Text("Clear Cache",style: TextStyle(color: theme.primary),),
                          ),
                        ),
                      ),
                    ),
                  
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
