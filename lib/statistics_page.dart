// lib/statistics_page.dart

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:webview_flutter/webview_flutter.dart';
// Import for web platform views
import 'dart:ui_web' as ui_web;
// ignore: avoid_web_libraries_in_flutter
import 'package:web/web.dart' as web;

class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  // --- DEĞİŞTİRİLECEK ALAN ---
  // Looker Studio'dan kopyaladığınız URL'yi buraya yapıştırın
  final String dashboardUrl = const String.fromEnvironment('FLUTTER_WEB_DASHBOARD_URL');
  // ----------------------------
  
  // DÜZELTME: Kontrolcü burada 'late final' olarak tanımlanır.
  // Bu, "bu değişkene initState içinde kesinlikle bir değer atayacağım" demektir.
  late final WebViewController _controller;
  var loadingPercentage = 0;
  late final String _viewId;
  
  @override
  void initState() {
    super.initState();
    _viewId = 'dashboard-iframe-${DateTime.now().microsecondsSinceEpoch}';
    if (dashboardUrl.isNotEmpty && !kIsWeb) {
      _initializeWebView();
    }
  }

  void _initializeWebView() {
    // DÜZELTME: Kontrolcü, sayfa ilk oluşturulurken initState içinde oluşturulur.
    // Bu, 'build' metodu çalışmadan önce tamamlanır.
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            if (mounted) setState(() => loadingPercentage = 0);
          },
          onProgress: (progress) {
            if (mounted) setState(() => loadingPercentage = progress);
          },
          onPageFinished: (url) {
            if (mounted) setState(() => loadingPercentage = 100);
          },
        ),
      )
      ..loadRequest(Uri.parse(dashboardUrl));
  }

  @override
  Widget build(BuildContext context) {
    if (dashboardUrl.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('İnteraktif Dashboard'),
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'Dashboard URL\'si yapılandırılmamış. Lütfen .vscode/launch.json dosyasındaki FLUTTER_WEB_DASHBOARD_URL değişkenine geçerli bir URL girin ve uygulamayı yeniden başlatın.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('İnteraktif Dashboard'),
        // --- YENİ EKLENEN BÖLÜM ---
        actions: [
          if (!kIsWeb)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Sayfayı Yenile',
              onPressed: () => _controller.reload(),
            ),
        ],
        // --- YENİ BÖLÜM SONU ---
      ),
      // DÜZELTME: body, kontrolcüyü kullanır. Bu aşamada initState çoktan
      // çalıştığı için kontrolcü başlatılmıştır ve hata oluşmaz.
      body: kIsWeb 
          ? _buildWebView()
          : _buildMobileView(),
    );
  }

  Widget _buildWebView() {
    // Register view factory
    
    // Register the view factory
    if (kIsWeb) {
      ui_web.platformViewRegistry.registerViewFactory(_viewId, (int viewId) {
        final element = web.HTMLIFrameElement()
          ..src = dashboardUrl
          ..style.border = 'none'
          ..allowFullscreen = true
          ..style.width = '100%'
          ..style.height = '100%';
        return element;
      });
    }

    return SizedBox(
      width: MediaQuery.of(context).size.width,
      height: MediaQuery.of(context).size.height,
      child: HtmlElementView(viewType: _viewId),
    );
  }

  Widget _buildMobileView() {
    return Stack(
      children: [
        WebViewWidget(controller: _controller),
        if (loadingPercentage < 100)
          LinearProgressIndicator(
            value: loadingPercentage / 100.0,
          ),
      ],
    );
  }
}