import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:typed_data';

class PlatformImage extends StatelessWidget {
  final File? file;
  final String? networkUrl;
  final String? assetPath;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final Widget? placeholder;
  final Widget? errorWidget;

  const PlatformImage({
    super.key,
    this.file,
    this.networkUrl,
    this.assetPath,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
  }) : assert(file != null || networkUrl != null || assetPath != null);

  @override
  Widget build(BuildContext context) {
    // Priority 1: Network URL
    if (networkUrl != null && networkUrl!.isNotEmpty) {
      return Image.network(
        networkUrl!,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return placeholder ?? const CircularProgressIndicator();
        },
        errorBuilder: (context, error, stackTrace) {
          return errorWidget ?? const Icon(Icons.error);
        },
      );
    }
    
    // Priority 2: Asset
    if (assetPath != null) {
      return Image.asset(
        assetPath!,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) {
          return errorWidget ?? const Icon(Icons.error);
        },
      );
    }
    
    // Priority 3: File (with web handling)
    if (file != null) {
      if (kIsWeb) {
        return FutureBuilder<Uint8List>(
          future: file!.readAsBytes(),
          builder: (context, snapshot) {
            if (snapshot.hasData) {
              return Image.memory(
                snapshot.data!,
                width: width,
                height: height,
                fit: fit,
              );
            } else if (snapshot.hasError) {
              return errorWidget ?? const Icon(Icons.error);
            } else {
              return placeholder ?? const CircularProgressIndicator();
            }
          },
        );
      } else {
        return Image.file(
          file!,
          width: width,
          height: height,
          fit: fit,
        );
      }
    }
    
    return errorWidget ?? const Icon(Icons.image);
  }
}