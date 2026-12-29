import 'package:flutter/material.dart';
import '../../core/icon_fonts/broken_icons.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';

class ArchiveCreationResult {
  final String archiveName;
  final String format;
  final int compressionLevel;
  final String? password;
  final int? splitSizeMB;
  final bool deleteSource;
  final bool separateArchives;

  ArchiveCreationResult({
    required this.archiveName,
    required this.format,
    required this.compressionLevel,
    this.password,
    this.splitSizeMB,
    required this.deleteSource,
    required this.separateArchives,
  });
}

class CreateArchiveDialog extends StatefulWidget {
  final String initialName;
  final bool isMultiSelection;

  const CreateArchiveDialog({
    super.key,
    required this.initialName,
    this.isMultiSelection = false,
  });

  static Future<ArchiveCreationResult?> show(BuildContext context, {required String initialName, bool isMultiSelection = false}) {
    return showDialog<ArchiveCreationResult>(
      context: context,
      builder: (_) => CreateArchiveDialog(initialName: initialName, isMultiSelection: isMultiSelection),
    );
  }

  @override
  State<CreateArchiveDialog> createState() => _CreateArchiveDialogState();
}

class _CreateArchiveDialogState extends State<CreateArchiveDialog> {
  late TextEditingController _nameController;
  late TextEditingController _passwordController;
  late TextEditingController _confirmPasswordController;
  late TextEditingController _splitController;
  final _confirmPasswordFocus = FocusNode();
  String _format = 'zip';
  int _compressionLevel = 6; // Standard
  bool _deleteSource = false;
  bool _separateArchives = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _passwordMismatch = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _passwordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
    _splitController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _splitController.dispose();
    _confirmPasswordFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // showDialog 内部已按 viewInsets 上移弹窗，无需额外 AnimatedPadding（会叠加压扁内容）
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: theme.colorScheme.surface,
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Broken.archive_add, color: theme.colorScheme.primary, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    L10n.of(context).msg25f747ce,
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Archive Name
              if (!_separateArchives) ...[
                TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: L10n.of(context).ui_archive_name,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: const Icon(Broken.box),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Format Selection
              DropdownButtonFormField<String>(
                value: _format,
                decoration: InputDecoration(
                  labelText: L10n.of(context).msged5f808e,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Broken.document_code),
                ),
                items: const [
                  DropdownMenuItem(value: 'zip', child: Text('ZIP')),
                  DropdownMenuItem(value: '7z', child: Text('7Z')),
                  DropdownMenuItem(value: 'tar', child: Text('TAR')),
                  DropdownMenuItem(value: 'tar.gz', child: Text('TAR.GZ')),
                  DropdownMenuItem(value: 'tar.bz2', child: Text('TAR.BZ2')),
                  DropdownMenuItem(value: 'tar.lz4', child: Text('TAR.LZ4')),
                  DropdownMenuItem(value: 'tar.zst', child: Text('TAR.ZSTD')),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _format = val;
                      if (_format != 'zip' && _format != '7z') {
                        _passwordController.clear();
                        _confirmPasswordController.clear();
                        _passwordMismatch = false;
                      }
                    });
                  }
                },
              ),
              const SizedBox(height: 16),

              // 更多：压缩级别、密码（双行确认）、分卷与删除原文件
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(top: 4, bottom: 8),
                  leading: Icon(Broken.settings, color: theme.colorScheme.primary),
                  title: Text(
                    L10n.of(context).ui_more,
                    style: theme.textTheme.titleSmall,
                  ),
                  children: [
                    // Compression Level
                    Text(
                      '${L10n.of(context).ui_compression_level}${_getCompressionLabel(context, _compressionLevel)}',
                      style: theme.textTheme.titleSmall,
                    ),
                    Slider(
                      value: _compressionLevel.toDouble(),
                      min: 0,
                      max: 9,
                      divisions: 3,
                      label: _getCompressionLabel(context, _compressionLevel),
                      onChanged: (val) {
                        setState(() {
                          _compressionLevel = val.toInt();
                        });
                      },
                    ),
                    const SizedBox(height: 8),

                    // Password Protection (ZIP / 7z；7z 为 AES-256 加密)
                    if (_format == 'zip' || _format == '7z') ...[
                      TextField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.next,
                        onSubmitted: (_) => FocusScope.of(context).requestFocus(_confirmPasswordFocus),
                        onChanged: (_) {
                          if (_passwordMismatch) {
                            setState(() => _passwordMismatch = false);
                          }
                        },
                        decoration: InputDecoration(
                          labelText: L10n.of(context).msgeec70cd2,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          prefixIcon: const Icon(Broken.lock),
                          suffixIcon: IconButton(
                            icon: Icon(_obscurePassword ? Broken.eye_slash : Broken.eye),
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _confirmPasswordController,
                        focusNode: _confirmPasswordFocus,
                        obscureText: _obscureConfirmPassword,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => FocusScope.of(context).unfocus(),
                        onChanged: (_) {
                          if (_passwordMismatch) {
                            setState(() => _passwordMismatch = false);
                          }
                        },
                        decoration: InputDecoration(
                          labelText: L10n.of(context).vault_confirm_password,
                          errorText: _passwordMismatch ? L10n.of(context).vault_pins_mismatch : null,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          prefixIcon: const Icon(Broken.lock),
                          suffixIcon: IconButton(
                            icon: Icon(_obscureConfirmPassword ? Broken.eye_slash : Broken.eye),
                            onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Split Size
                    TextField(
                      controller: _splitController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: L10n.of(context).mb,
                        helperText: L10n.of(context).msgac52af6a,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        prefixIcon: const Icon(Broken.scissor),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Checkbox: Delete Source Files
                    CheckboxListTile(
                      value: _deleteSource,
                      title: Text(L10n.of(context).ui_delete_source_after),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      onChanged: (val) {
                        setState(() {
                          _deleteSource = val ?? false;
                        });
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Checkbox: Separate Archives
              if (widget.isMultiSelection)
                CheckboxListTile(
                  value: _separateArchives,
                  title: Text(L10n.of(context).msgdf2ef7f5),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  onChanged: (val) {
                    setState(() {
                      _separateArchives = val ?? false;
                    });
                  },
                ),

              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(L10n.of(context).ui_cancel),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: () {
                      final name = _nameController.text.trim();
                      if (!_separateArchives && name.isEmpty) {
                        return;
                      }
                      // 双行密码一致性校验，避免用户输错密码后无法解压
                      if (_passwordController.text != _confirmPasswordController.text) {
                        setState(() => _passwordMismatch = true);
                        return;
                      }
                      final int? split = int.tryParse(_splitController.text.trim());

                      Navigator.pop(
                        context,
                        ArchiveCreationResult(
                          archiveName: name.isEmpty ? 'archive' : name,
                          format: _format,
                          compressionLevel: _compressionLevel,
                          password: _passwordController.text.isNotEmpty ? _passwordController.text : null,
                          splitSizeMB: (split != null && split > 0) ? split : null,
                          deleteSource: _deleteSource,
                          separateArchives: _separateArchives,
                        ),
                      );
                    },
                    child: Text(L10n.of(context).msg25f747ce),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getCompressionLabel(BuildContext context, int level) {
    final l10n = L10n.of(context);
    if (level == 0) return l10n.ui_no_compression;
    if (level == 3) return l10n.ui_fast;
    if (level == 6) return l10n.ui_standard;
    return l10n.ui_maximum;
  }
}
