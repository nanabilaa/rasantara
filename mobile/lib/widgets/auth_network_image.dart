import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../core/theme.dart';

class AuthNetworkImage extends StatefulWidget {
  const AuthNetworkImage({
    super.key,
    required this.url,
    this.token,
    this.height = 215,
    this.width = double.infinity,
    this.fit = BoxFit.cover,
  });

  final String url;
  final String? token;
  final double height;
  final double width;
  final BoxFit fit;

  @override
  State<AuthNetworkImage> createState() => _AuthNetworkImageState();
}

class _AuthNetworkImageState extends State<AuthNetworkImage> {
  static final Map<String, Uint8List> _cache = {};
  Future<Uint8List>? _bytesFuture;

  bool get _requiresAuthenticatedFetch =>
      widget.token != null && widget.token!.isNotEmpty;

  String get _cacheKey => '${widget.url}|${widget.token ?? ''}';

  @override
  void initState() {
    super.initState();
    _initFetch();
  }

  @override
  void didUpdateWidget(covariant AuthNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url || oldWidget.token != widget.token) {
      _initFetch();
    }
  }

  void _initFetch() {
    if (_requiresAuthenticatedFetch) {
      _bytesFuture = _fetchAuthenticatedBytes();
    } else {
      _bytesFuture = null;
    }
  }

  Future<Uint8List> _fetchAuthenticatedBytes() async {
    final cached = _cache[_cacheKey];
    if (cached != null) return cached;

    final headers = <String, String>{};
    if (widget.token != null && widget.token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer ${widget.token}';
    }

    final response = await http
        .get(Uri.parse(widget.url), headers: headers)
        .timeout(const Duration(seconds: 15));

    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        response.bodyBytes.isNotEmpty) {
      _cache[_cacheKey] = response.bodyBytes;
      return response.bodyBytes;
    }

    throw Exception('HTTP ${response.statusCode}');
  }

  Widget _loadingBox() => Container(
        height: widget.height,
        width: widget.width,
        color: AppColors.field,
        child: const Center(
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );

  Widget _errorBox([Object? err]) {
    if (err != null) {
      debugPrint('AuthNetworkImage error (${widget.url}): $err');
    }
    return Container(
      height: widget.height,
      width: widget.width,
      color: AppColors.field,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.broken_image_outlined,
            color: AppColors.muted,
            size: 40,
          ),
          SizedBox(height: 8),
          Text(
            'Gambar tidak dapat dimuat',
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_requiresAuthenticatedFetch) {
      return Image.network(
        widget.url,
        height: widget.height,
        width: widget.width,
        fit: widget.fit,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return _loadingBox();
        },
        errorBuilder: (context, error, stackTrace) => _errorBox(error),
      );
    }

    return FutureBuilder<Uint8List>(
      future: _bytesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _loadingBox();
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return _errorBox(snapshot.error);
        }
        return Image.memory(
          snapshot.data!,
          height: widget.height,
          width: widget.width,
          fit: widget.fit,
          errorBuilder: (context, error, stackTrace) => _errorBox(error),
        );
      },
    );
  }
}
