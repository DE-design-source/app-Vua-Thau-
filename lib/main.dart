import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';
import 'page.dart';
import 'screens/home_shell.dart';
import 'screens/guest.dart';
import 'screens/nt.dart';
import 'stamp.dart' show loadStampLogo;
import 'toast.dart';
import 'ui.dart';

final navKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  loadStampLogo(); // logo in lên ảnh: nạp sẵn cho khung ngắm
  runApp(const VuaThauApp());
}

class VuaThauApp extends StatelessWidget {
  const VuaThauApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vua Thầu Map',
      debugShowCheckedModeBanner: false,
      navigatorKey: navKey,
      navigatorObservers: [routeObserver],
      // Hệ thiết kế mới: font Be Vietnam Pro, không lớp phủ màu M3, góc 8 (ô, nút) / 12 (hộp thoại, thẻ)
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'BeVietnamPro',
        colorScheme: ColorScheme.fromSeed(
          seedColor: C.navy,
          primary: C.blue,
          secondary: C.amber,
          surface: Colors.white,
        ).copyWith(surfaceTint: Colors.transparent, outline: C.field, outlineVariant: C.line, error: C.bad),
        scaffoldBackgroundColor: C.bg,
        dividerColor: C.line,
        dividerTheme: const DividerThemeData(color: C.line, thickness: 1, space: 1),
        textSelectionTheme: TextSelectionThemeData(cursorColor: C.text, selectionColor: C.blue.withValues(alpha: .25), selectionHandleColor: C.blue),
        progressIndicatorTheme: const ProgressIndicatorThemeData(color: C.blue),
        dialogTheme: DialogThemeData(
          backgroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.card), side: const BorderSide(color: C.line2)),
          titleTextStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: C.text, letterSpacing: -0.2),
          contentTextStyle: const TextStyle(fontSize: 14.5, color: C.muted, height: 1.45),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(R.card))),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: C.blue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.ctl))),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: C.text,
          elevation: 0,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.ctl)),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: Colors.white,
          side: const BorderSide(color: C.line2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          labelStyle: const TextStyle(fontSize: 13.5, color: C.text),
        ),
        navigationBarTheme: const NavigationBarThemeData(elevation: 0, surfaceTintColor: Colors.transparent, shadowColor: Colors.transparent),
      ),
      builder: (context, child) => ToastHost(child: child ?? const SizedBox()),
      home: const Boot(),
    );
  }
}

/// Lấy cấu hình máy chủ + token đã lưu, rồi mở Đăng nhập hoặc app.
class Boot extends StatefulWidget {
  const Boot({super.key});
  @override
  State<Boot> createState() => _BootState();
}

class _BootState extends State<Boot> {
  String state = 'wait'; // wait | ok | off

  @override
  void initState() {
    super.initState();
    // Đăng nhập / đăng xuất / hết phiên: đóng mọi màn đang mở, về màn gốc.
    authed.addListener(_reset);
    run();
  }

  @override
  void dispose() {
    authed.removeListener(_reset);
    super.dispose();
  }

  void _reset() {
    tabIndex.value = 0;
    navKey.currentState?.popUntil((r) => r.isFirst);
  }

  Future<void> run() async {
    setState(() => state = 'wait');
    try {
      await start();
      if (mounted) setState(() => state = 'ok');
      checkUpdate();
    } catch (_) {
      if (mounted) setState(() => state = 'off');
    }
  }

  /// App cài từ link Zalo (APK) không tự cập nhật: hỏi máy chủ bản mới nhất, mới hơn thì mời tải về cài đè.
  Future<void> checkUpdate() async {
    if (kDebugMode || kIsWeb) return; // bản web luôn là bản mới nhất
    try {
      final mine = int.tryParse((await PackageInfo.fromPlatform()).buildNumber) ?? 0;
      final r = await http.get(Uri.parse('$host/tai-app/phien-ban')).timeout(const Duration(seconds: 10));
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      final code = (j['code'] as num?)?.toInt() ?? 0;
      final ctx = navKey.currentContext;
      if (code <= mine || ctx == null || !ctx.mounted) return;
      final ok = await confirm(
        ctx,
        title: 'Có bản app mới',
        text: 'Bản ${j['version']} đã có. Tải về và cài đè lên, tài khoản và hồ sơ vẫn giữ nguyên.',
        ok: 'Tải về',
        cancel: 'Để sau',
        danger: false,
      );
      if (ok) await launchUrl(Uri.parse('$host/tai-app'), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (state == 'wait') {
      return const Scaffold(backgroundColor: C.navy, body: Center(child: Brand(height: 48, map: true)));
    }
    if (state == 'off') {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: C.navy,
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 16,
                children: [
                  const Ic('alert', color: C.amber, size: 40),
                  const Text(
                    'Không kết nối được máy chủ',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  const Text('Kiểm tra Wi-Fi hoặc 4G rồi thử lại.', textAlign: TextAlign.center, style: TextStyle(color: C.heroMuted)),
                  Btn('Thử lại', kind: BtnKind.primary, onPressed: run),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return ValueListenableBuilder<bool>(
      valueListenable: authed,
      // chưa đăng nhập: bản free (bản đồ, công trình, quy hoạch), có nút Đăng nhập (góp ý 23/11/2026)
      // nhà thầu: giao diện riêng (dự án + nhật ký thi công); CTV: hồ sơ nghiệm thu
      builder: (context, ok, _) => !ok
          ? const GuestShell()
          : ValueListenableBuilder<Json?>(
              valueListenable: me,
              builder: (context, u, _) => u?['role'] == 'nhathau' ? const NtShell() : const HomeShell(),
            ),
    );
  }
}
