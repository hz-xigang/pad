import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../http/ApiClient.dart';
import '../../provider/ServerConfigProvider.dart';
import '../../util/feedback_util.dart';

class ServerSettingsPage extends StatefulWidget {
  const ServerSettingsPage({super.key});

  @override
  State<ServerSettingsPage> createState() => _ServerSettingsPageState();
}

class _ServerSettingsPageState extends State<ServerSettingsPage> {
  final TextEditingController _ipController = TextEditingController();
  final TextEditingController _portController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadCurrentConfig();
    _ipController.addListener(_onInputChanged);
    _portController.addListener(_onInputChanged);
  }

  void _onInputChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadCurrentConfig() async {
    final ip = await ServerConfigProvider.getIp();
    final port = await ServerConfigProvider.getPort();
    if (!mounted) return;
    _ipController.text = ip;
    _portController.text = port;
  }

  @override
  void dispose() {
    _ipController.removeListener(_onInputChanged);
    _portController.removeListener(_onInputChanged);
    _ipController.dispose();
    _portController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final ip = _ipController.text.trim();
    final port = _portController.text.trim();

    if (ip.isEmpty) {
      FeedbackUtil.showError('请输入服务器 IP 地址');
      return;
    }

    if (port.isEmpty) {
      FeedbackUtil.showError('请输入端口号');
      return;
    }

    final portNum = int.tryParse(port);
    if (portNum == null || portNum < 1 || portNum > 65535) {
      FeedbackUtil.showError('端口号必须是 1~65535 之间的整数');
      return;
    }

    FocusScope.of(context).unfocus();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    await ApiClient.instance.updateServerAddress(ip: ip, port: port);

    if (!mounted) return;
    FeedbackUtil.showSuccess('保存成功');
    Navigator.pop(context);
  }

  Future<void> _handleResetDefault() async {
    await ApiClient.instance.resetServerAddress();
    await _loadCurrentConfig();
    if (!mounted) return;
    FeedbackUtil.showSuccess('已恢复默认地址');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final previewUrl = ServerConfigProvider.buildBaseUrl(
      _ipController.text.isEmpty ? '...' : _ipController.text,
      _portController.text,
    );

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF343946),
              Color(0xFFE9EEF8),
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 820;
              final outerHorizontal = constraints.maxWidth < 600 ? 20.0 : 32.0;
              final outerVertical = compact ? 12.0 : 20.0;
              final cardHorizontal = compact ? 24.0 : 32.0;
              final cardTop = compact ? 24.0 : 32.0;
              final cardBottom = compact ? 24.0 : 28.0;
              final fieldGap = compact ? 14.0 : 18.0;
              final buttonGap = compact ? 22.0 : 28.0;
              final buttonHeight = compact ? 58.0 : 68.0;
              final cardWidth = constraints.maxWidth < 600
                  ? constraints.maxWidth - (outerHorizontal * 2)
                  : 460.0;
              final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

              return Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: outerHorizontal,
                  vertical: outerVertical,
                ),
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.manual,
                  padding: EdgeInsets.only(bottom: keyboardInset),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - (outerVertical * 2),
                    ),
                    child: Center(
                      child: SizedBox(
                        width: cardWidth,
                        child: Container(
                          padding: EdgeInsets.fromLTRB(
                            cardHorizontal,
                            cardTop,
                            cardHorizontal,
                            cardBottom,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(36),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x3318223D),
                                blurRadius: 40,
                                offset: Offset(0, 24),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE7EEFF),
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    child: const Icon(
                                      Icons.settings_ethernet,
                                      size: 28,
                                      color: Color(0xFF3D63F0),
                                    ),
                                  ),
                                  const Spacer(),
                                  TextButton.icon(
                                    onPressed: () => Navigator.pop(context),
                                    icon: const Icon(Icons.arrow_back, size: 18),
                                    label: const Text('返回登录'),
                                    style: TextButton.styleFrom(
                                      foregroundColor: const Color(0xFF41495C),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              Text(
                                '接口维护设置',
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF141B2D),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '当前地址：$previewUrl',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: const Color(0xFF7B8498),
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text(
                                '服务器 IP / 域名',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: const Color(0xFF41495C),
                                ),
                              ),
                              const SizedBox(height: 10),
                              _SettingsInput(
                                controller: _ipController,
                                icon: Icons.dns_outlined,
                                hintText: '例如 192.168.1.100',
                                compact: compact,
                              ),
                              SizedBox(height: fieldGap),
                              Text(
                                '端口 (Port)',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: const Color(0xFF41495C),
                                ),
                              ),
                              const SizedBox(height: 10),
                              _SettingsInput(
                                controller: _portController,
                                icon: Icons.numbers_outlined,
                                hintText: '例如 7100',
                                keyboardType: TextInputType.number,
                                compact: compact,
                              ),
                              SizedBox(height: buttonGap),
                              Row(
                                children: [
                                  Expanded(
                                    child: SizedBox(
                                      height: buttonHeight,
                                      child: OutlinedButton(
                                        onPressed: _handleResetDefault,
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: const Color(0xFF41495C),
                                          side: const BorderSide(
                                            color: Color(0xFFD0D7E5),
                                            width: 1.5,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(24),
                                          ),
                                          textStyle: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        child: const Text('恢复默认'),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    flex: 2,
                                    child: SizedBox(
                                      height: buttonHeight,
                                      child: ElevatedButton(
                                        onPressed: _handleSave,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFF3D63F0),
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(24),
                                          ),
                                          textStyle: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        child: const Text('保存配置'),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SettingsInput extends StatelessWidget {
  const _SettingsInput({
    required this.controller,
    required this.icon,
    required this.hintText,
    this.keyboardType,
    this.compact = false,
  });

  final TextEditingController controller;
  final IconData icon;
  final String hintText;
  final TextInputType? keyboardType;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w500,
        color: Color(0xFF22283A),
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(
          fontSize: 16,
          color: Color(0xFFADB5BD),
        ),
        prefixIcon: Icon(icon, size: 26, color: const Color(0xFF4D5260)),
        filled: true,
        fillColor: const Color(0xFFF5F7FE),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 0,
        ),
        constraints: BoxConstraints(minHeight: compact ? 68 : 78),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(22),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(22),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(22),
          borderSide: const BorderSide(color: Color(0xFF3D63F0), width: 1.5),
        ),
      ),
    );
  }
}
