import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/network_connection_model.dart';
import '../../services/network_connections_service.dart';
import '../../services/settings_backup_service.dart';
import 'internal_file_picker_screen.dart';
import 'remote_directory_picker_screen.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';
import '../widgets/circled_back_button.dart';

class BackupSettingsScreen extends StatefulWidget {
  const BackupSettingsScreen({super.key});

  @override
  State<BackupSettingsScreen> createState() => _BackupSettingsScreenState();
}

class _BackupSettingsScreenState extends State<BackupSettingsScreen> {
  String _backupDirPath = SettingsBackupService.defaultBackupDirPath;
  final List<BackupFileInfo> _backupFiles = [];
  String? _selectedBackupPath;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBackupInfo();
  }

  Future<void> _loadBackupInfo() async {
    setState(() => _isLoading = true);
    final dirPath = await SettingsBackupService.getBackupDirPath();
    final files = await SettingsBackupService.listBackupFiles(dirPath);
    if (mounted) {
      setState(() {
        _backupDirPath = dirPath;
        _backupFiles
          ..clear()
          ..addAll(files);
        if (_selectedBackupPath != null &&
            !files.any((f) => f.path == _selectedBackupPath)) {
          _selectedBackupPath = files.isNotEmpty ? files.first.path : null;
        } else if (_selectedBackupPath == null && files.isNotEmpty) {
          _selectedBackupPath = files.first.path;
        }
        _isLoading = false;
      });
    }
  }

  Future<void> _showPathPicker() async {
    final theme = Theme.of(context);
    final l10n = L10n.of(context);
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Text(
                  l10n.ui_select_backup_path,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: Icon(Icons.sd_storage, color: theme.colorScheme.primary),
                title: Text(
                  l10n.ui_backup_path_local,
                  style: TextStyle(color: theme.colorScheme.onSurface),
                ),
                onTap: () => Navigator.pop(ctx, 'local'),
              ),
              ListTile(
                leading: Icon(Icons.cloud, color: theme.colorScheme.primary),
                title: Text(
                  l10n.ui_backup_path_remote,
                  style: TextStyle(color: theme.colorScheme.onSurface),
                ),
                onTap: () => Navigator.pop(ctx, 'remote'),
              ),
            ],
          ),
        ),
      ),
    );

    if (choice == null) return;

    if (choice == 'local') {
      final pickedPaths = await InternalFilePickerScreen.show(
        context,
        rootPath: '/storage/emulated/0',
        pickDirectory: true,
      );
      if (pickedPaths != null && pickedPaths.isNotEmpty) {
        final selectedPath = pickedPaths.first;
        await SettingsBackupService.setBackupDirPath(selectedPath);
        await _loadBackupInfo();
      }
    } else if (choice == 'remote') {
      final conn = await _showConnectionPicker();
      if (conn == null) return;
      if (!mounted) return;
      final pickedPath = await RemoteDirectoryPickerScreen.show(context, conn);
      if (pickedPath != null && pickedPath.isNotEmpty) {
        final remoteUri = SettingsBackupService.buildRemotePath(conn.id, pickedPath);
        await SettingsBackupService.setBackupDirPath(remoteUri);
        await _loadBackupInfo();
      }
    }
  }

  Future<NetworkConnectionModel?> _showConnectionPicker() async {
    final theme = Theme.of(context);
    final l10n = L10n.of(context);
    final connections = NetworkConnectionsService.getConnections();

    if (connections.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.ui_no_remote_connections)),
        );
      }
      return null;
    }

    return showModalBottomSheet<NetworkConnectionModel>(
      context: context,
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(
                l10n.ui_select_remote_connection,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: connections.length,
                itemBuilder: (ctx, idx) {
                  final conn = connections[idx];
                  return ListTile(
                    leading: Icon(
                      _connectionIcon(conn.type),
                      color: theme.colorScheme.primary,
                    ),
                    title: Text(
                      conn.name,
                      style: TextStyle(color: theme.colorScheme.onSurface),
                    ),
                    subtitle: Text(
                      '${conn.type} · ${conn.host}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                    onTap: () => Navigator.pop(ctx, conn),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _connectionIcon(String type) {
    switch (type.toUpperCase()) {
      case 'FTP':
        return Icons.folder_shared;
      case 'SFTP':
        return Icons.security;
      case 'WEBDAV':
        return Icons.cloud;
      case 'SMB':
      case 'SAMBA':
      case 'CIFS':
        return Icons.storage;
      case 'SAF':
        return Icons.folder_copy;
      default:
        return Icons.cloud_queue;
    }
  }

  /// 口令输入弹窗（恢复加密备份场景）。返回 null = 用户取消。
  Future<String?> _showPassphraseDialog({
    required String title,
    required String hint,
    String? errorText,
  }) async {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) {
        String? dialogError = errorText;
        return StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            backgroundColor: theme.scaffoldBackgroundColor,
            title: Text(title, style: TextStyle(color: theme.colorScheme.onSurface)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hint,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  obscureText: true,
                  autofocus: true,
                  onChanged: (_) {
                    if (dialogError != null) {
                      setDialogState(() => dialogError = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: title,
                    errorText: dialogError,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, null),
                child: Text(l10n.ui_cancel, style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.7))),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, controller.text),
                child: Text(l10n.ui_confirm),
              ),
            ],
          ),
        );
      },
    );
    controller.dispose();
    return result;
  }

  Future<void> _performBackup() async {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);

    // 勾选「加密此备份」后才展示双行口令输入（口令 + 确认口令），
    // 确保用户不会因输错口令导致备份无法恢复；未勾选则不加密。
    final passphraseController = TextEditingController();
    final confirmController = TextEditingController();
    final confirmFocus = FocusNode();
    bool encrypt = false;
    String? passphraseError;
    String? confirmError;

    final confirmed = await showDialog<bool>(
      context: context,
      // showDialog 内部已按 viewInsets 上移弹窗；不再额外加 AnimatedPadding，
      // 否则键盘高度叠加两次会把 content 压扁。content 用 SingleChildScrollView
      // 保证两行口令框在键盘弹出时仍可滚动点到。
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
            backgroundColor: theme.scaffoldBackgroundColor,
            title: Text(l10n.ui_backup_confirm_title, style: TextStyle(color: theme.colorScheme.onSurface)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.ui_backup_confirm_message(_backupDirPath),
                    style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.8)),
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    value: encrypt,
                    title: Text(
                      l10n.ui_backup_encrypt_option,
                      style: TextStyle(color: theme.colorScheme.onSurface),
                    ),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (val) {
                      setDialogState(() {
                        encrypt = val ?? false;
                        passphraseError = null;
                        confirmError = null;
                        if (!encrypt) {
                          passphraseController.clear();
                          confirmController.clear();
                        }
                      });
                    },
                  ),
                  if (encrypt) ...[
                    const SizedBox(height: 8),
                    TextField(
                      controller: passphraseController,
                      obscureText: true,
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) => FocusScope.of(ctx).requestFocus(confirmFocus),
                      onChanged: (_) {
                        if (passphraseError != null || confirmError != null) {
                          setDialogState(() {
                            passphraseError = null;
                            confirmError = null;
                          });
                        }
                      },
                      decoration: InputDecoration(
                        labelText: l10n.ui_backup_passphrase_title,
                        errorText: passphraseError,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirmController,
                      focusNode: confirmFocus,
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => FocusScope.of(ctx).unfocus(),
                      onChanged: (_) {
                        if (passphraseError != null || confirmError != null) {
                          setDialogState(() {
                            passphraseError = null;
                            confirmError = null;
                          });
                        }
                      },
                      decoration: InputDecoration(
                        labelText: l10n.vault_confirm_password,
                        errorText: confirmError,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l10n.ui_cancel, style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.7))),
              ),
              FilledButton(
                onPressed: () {
                  if (encrypt) {
                    final pass = passphraseController.text;
                    if (pass.trim().isEmpty) {
                      setDialogState(() => passphraseError = l10n.ui_backup_passphrase_empty);
                      return;
                    }
                    if (pass != confirmController.text) {
                      setDialogState(() => confirmError = l10n.vault_pins_mismatch);
                      return;
                    }
                  }
                  Navigator.pop(ctx, true);
                },
                child: Text(l10n.ui_confirm),
              ),
            ],
          ),
        ),
    );

    final text = passphraseController.text;
    passphraseController.dispose();
    confirmController.dispose();
    confirmFocus.dispose();
    if (confirmed != true) return;

    // 未勾选加密 = 生成不加密备份，备份文件不含口令。
    final passphrase = encrypt && text.trim().isNotEmpty ? text : null;

    final success = await SettingsBackupService.backupSettings(
      context,
      passphrase: passphrase,
    );
    if (success) {
      await _loadBackupInfo();
    }
  }

  Future<void> _performRestore() async {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);

    if (_selectedBackupPath == null || _selectedBackupPath!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.ui_please_select_backup_file),
          behavior: SnackBarBehavior.floating,
          backgroundColor: theme.colorScheme.error,
        ),
      );
      return;
    }

    // 先弹窗提示需要重启应用，复用恢复成功后的重启提示文案
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.scaffoldBackgroundColor,
        title: Text(l10n.ui_restore_restart_title, style: TextStyle(color: theme.colorScheme.onSurface)),
        content: Text(
          l10n.ui_restore_restart_message,
          style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.ui_cancel, style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.7))),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.ui_confirm),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final result = await SettingsBackupService.restoreSettings(
      context,
      _selectedBackupPath!,
      askPassphrase: (wrong) => _showPassphraseDialog(
        title: l10n.ui_restore_passphrase_title,
        hint: l10n.ui_restore_passphrase_hint,
        errorText: wrong ? l10n.ui_backup_passphrase_wrong : null,
      ),
    );
    if (result.success && mounted) {
      // issue #79：加密备份口令未通过时服务层已返回 success=false 并提示，
      // 不会走到这里；能到这里即代表全部设置（含敏感块）已恢复成功。
      // 直接重启应用，不再额外弹窗。
      SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = L10n.of(context);

    final scaffoldBg = theme.scaffoldBackgroundColor;
    final cardBg = isDark
        ? Colors.white.withValues(alpha: 0.04)
        : Colors.black.withValues(alpha: 0.03);
    final borderCol = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.08);

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        leading: const CircledBackButton(),
        title: Text(l10n.msgb4fbc92c),
        backgroundColor: scaffoldBg,
        elevation: 0,
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
        titleTextStyle: theme.textTheme.titleLarge?.copyWith(
          color: theme.colorScheme.onSurface,
          fontWeight: FontWeight.bold,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 备份卡片
          _buildCard(
            context: context,
            theme: theme,
            cardBg: cardBg,
            borderCol: borderCol,
            icon: Icons.backup,
            iconColor: Colors.blue,
            title: l10n.ui_backup_settings,
            subtitle: l10n.zenfilebackupssettings1,
            onTap: _performBackup,
          ),

          const SizedBox(height: 16),

          // 恢复卡片
          _buildCard(
            context: context,
            theme: theme,
            cardBg: cardBg,
            borderCol: borderCol,
            icon: Icons.restore,
            iconColor: Colors.orange,
            title: l10n.ui_restore_settings,
            subtitle: l10n.json1,
            onTap: _performRestore,
          ),

          const SizedBox(height: 24),

          // 备份信息
          _buildInfoSection(
            context: context,
            theme: theme,
            cardBg: cardBg,
            borderCol: borderCol,
          ),
        ],
      ),
    );
  }

  Widget _buildCard({
    required BuildContext context,
    required ThemeData theme,
    required Color cardBg,
    required Color borderCol,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      color: cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderCol),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoSection({
    required BuildContext context,
    required ThemeData theme,
    required Color cardBg,
    required Color borderCol,
  }) {
    final l10n = L10n.of(context);
    final isRemote = SettingsBackupService.isRemotePath(_backupDirPath);
    final displayPath = isRemote
        ? _backupDirPath
        : _backupDirPath;

    return Card(
      elevation: 0,
      color: cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderCol),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.ui_backup_info,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: _showPathPicker,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.folder_open,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          l10n.ui_select_backup_path,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildInfoRow(
              theme: theme,
              label: l10n.msg534c621a,
              value: displayPath,
            ),
            const SizedBox(height: 16),
            Text(
              '${l10n.ui_backup_file} (${_backupFiles.length})',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            if (_isLoading)
              const Center(child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ))
            else if (_backupFiles.isEmpty)
              Text(
                l10n.ui_no_backup_files,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              )
            else
              ..._backupFiles.map((file) => _buildBackupFileTile(file, theme)),
          ],
        ),
      ),
    );
  }

  Widget _buildBackupFileTile(BackupFileInfo file, ThemeData theme) {
    final isSelected = _selectedBackupPath == file.path;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        setState(() {
          _selectedBackupPath = file.path;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primary.withValues(alpha: 0.1)
              : theme.colorScheme.surface.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? theme.colorScheme.primary.withValues(alpha: 0.4)
                : theme.colorScheme.onSurface.withValues(alpha: 0.08),
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              size: 20,
              color: isSelected ? theme.colorScheme.primary : theme.colorScheme.onSurface.withValues(alpha: 0.4),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    file.name,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_formatFileSize(file.size)} · ${_formatDateTime(file.modified)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required ThemeData theme,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
            ),
          ),
        ),
      ],
    );
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}';
  }
}
