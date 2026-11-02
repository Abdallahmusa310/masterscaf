import 'package:easy_localization/easy_localization.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_version_repository.dart';

/// TODO: put your real Cloudflare Pages URL here.
const String kDownloadPageUrl = 'https://REPLACE-ME.pages.dev';

class VersionGate extends StatefulWidget {
  const VersionGate({super.key, required this.child});
  final Widget child;

  @override
  State<VersionGate> createState() => _VersionGateState();
}

class _VersionGateState extends State<VersionGate> with WidgetsBindingObserver {
  final _repo = AppVersionRepository();
  bool _blocked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    if (_blocked) return;
    final blocked = await _repo.isUpdateRequired();
    if (!mounted) return;
    if (blocked) setState(() => _blocked = true);
  }

  @override
  Widget build(BuildContext context) {
    return _blocked ? const UpdateRequiredScreen() : widget.child;
  }
}

class UpdateRequiredScreen extends StatelessWidget {
  const UpdateRequiredScreen({super.key});

  Future<void> _open() async {
    await launchUrl(
      Uri.parse(kDownloadPageUrl),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.system_update, size: 72),
                const SizedBox(height: 24),
                Text(
                  context.tr(LocaleKeys.update_title),
                  textAlign: TextAlign.center,
                  style: t.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(
                  context.tr(LocaleKeys.update_message),
                  textAlign: TextAlign.center,
                  style: t.bodyMedium,
                ),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: _open,
                  child: Text(context.tr(LocaleKeys.update_button)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
