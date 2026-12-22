import 'package:atomic_x_core/api/message/message_action_store.dart';
import 'dart:io';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart' hide AlertDialog;
import 'package:tencent_chat_uikit/src/file_picker/file_picker.dart';
import 'package:tencent_chat_uikit/src/message_list/message_list_config.dart';
import 'package:tencent_chat_uikit/src/message_list/utils/message_utils.dart';
import 'package:tencent_chat_uikit/src/message_list/widgets/message_status_mixin.dart';
import 'package:tencent_chat_uikit/src/permission/permission.dart';
import '../../../common/language/gen/chat_localizations.dart';

class FileMessageWidget extends StatefulWidget {
  final MessageInfo message;
  final bool isSelf;
  final double maxWidth;
  final VoidCallback? onLongPress;
  final MessageListStore? messageListStore;
  final GlobalKey? bubbleKey;
  final MessageListConfigProtocol config;
  final bool isInMergedDetailView;
  final Color? bubbleColor;

  const FileMessageWidget({
    super.key,
    required this.message,
    required this.isSelf,
    required this.maxWidth,
    required this.config,
    this.onLongPress,
    this.messageListStore,
    this.bubbleKey,
    this.isInMergedDetailView = false,
    this.bubbleColor,
  });

  @override
  State<FileMessageWidget> createState() => _FileMessageWidgetState();

  static String formatFileSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    } else if (bytes < 1024 * 1024) {
      double kb = bytes / 1024;
      return '${kb.toStringAsFixed(1)} KB';
    } else if (bytes < 1024 * 1024 * 1024) {
      double mb = bytes / (1024 * 1024);
      return '${mb.toStringAsFixed(1)} MB';
    } else {
      double gb = bytes / (1024 * 1024 * 1024);
      return '${gb.toStringAsFixed(1)} GB';
    }
  }

  static String? fileExtension(String? fileName) {
    if (fileName == null || fileName.isEmpty || !fileName.contains('.')) {
      return null;
    }

    return fileName.split('.').last.toLowerCase();
  }

  /// Same buckets as Android `resolveMessageFileTypeIcon` / iOS `fileTypeIcon`.
  static String fileTypeAssetName(String? fileExt) {
    switch (fileExt) {
      case 'pdf':
        return 'message_file_type_pdf.png';
      case 'ppt':
      case 'pptx':
      case 'key':
      case 'keynote':
        return 'message_file_type_ppt.png';
      case 'doc':
      case 'docx':
        return 'message_file_type_word.png';
      case 'xls':
      case 'xlsx':
      case 'csv':
      case 'numbers':
        return 'message_file_type_excel.png';
      case 'txt':
      case 'log':
      case 'md':
      case 'rtf':
        return 'message_file_type_txt.png';
      case 'zip':
      case 'rar':
      case '7z':
      case 'tar':
      case 'gz':
      case 'bz2':
        return 'message_file_type_zip.png';
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
      case 'bmp':
      case 'webp':
      case 'svg':
      case 'heic':
      case 'heif':
        return 'message_file_type_img.png';
      default:
        return 'message_file_type_unknown.png';
    }
  }

  static Color fileTypeColor(SemanticColorScheme colorsTheme, String? fileExt) {
    switch (fileExt) {
      case 'pdf':
        return colorsTheme.buttonColorHangupDefault;
      case 'doc':
      case 'docx':
      case 'txt':
        return colorsTheme.tagColorLevel1;
      case 'xls':
      case 'xlsx':
      case 'csv':
        return colorsTheme.buttonColorPrimaryDefault;
      case 'ppt':
      case 'pptx':
        return colorsTheme.tagColorLevel2;
      default:
        return colorsTheme.textColorTertiary;
    }
  }
}

/// Android `FileMessageRenderer` 和 iOS `MessageFileContentView` 的文件卡片都是 236。
const double _fileCardWidth = 236;

class _FileMessageWidgetState extends State<FileMessageWidget> with MessageStatusMixin {
  bool _isDownloading = false;

  @override
  void initState() {
    super.initState();
  }

  void _startDownload() {
    if (widget.messageListStore == null || widget.message.rawMessage == null) {
      return;
    }

    setState(() {
      _isDownloading = true;
    });

    MessageActionStore.create(widget.message)
        .downloadMedia()
        .then((_) {
      if (mounted) {
        setState(() {
          _isDownloading = false;
        });
      }
    }).catchError((error) {
      if (mounted) {
        setState(() {
          _isDownloading = false;
        });
      }
      debugPrint('downloadMessageResource failed: $error');
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = BaseThemeProvider.colorsOf(context);

    final statusAndTimeWidgets = buildStatusAndTimeWidgets(
      message: widget.message,
      isSelf: widget.isSelf,
      colors: colors,
      isShowTimeInBubble: widget.config.isShowTimeInBubble,
      enableReadReceipt: widget.config.enableReadReceipt,
      isInMergedDetailView: widget.isInMergedDetailView,
    );

    return GestureDetector(
      onTap: _handleTap,
      onLongPress: widget.onLongPress,
      child: Container(
        key: widget.bubbleKey,
        width: widget.maxWidth < _fileCardWidth ? widget.maxWidth : _fileCardWidth,
        margin: EdgeInsets.zero,
        decoration: _getBubbleDecoration(colors),
        padding: EdgeInsets.all(MetricsScheme.chatBubblePaddingH),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildFileContent(colors),
            if (statusAndTimeWidgets.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: statusAndTimeWidgets,
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _handleTap() async {
    final String? filePath = (widget.message.messagePayload as FileMessagePayload?)?.filePath;
    final bool isFileAvailable = filePath != null && filePath.isNotEmpty && File(filePath).existsSync();

    if (!isFileAvailable && !_isDownloading) {
      _startDownload();
      return;
    }

    if (_isDownloading) {
      return;
    }

    if (Platform.isAndroid) {
      final int? sdkInt = await Permission.androidSdkInt();
      if (sdkInt != null && sdkInt <= 32) {
        if (!mounted) return;
        final bool granted = await Permission.checkAndRequest(context, [PermissionType.storage]);
        if (!granted) return;
      }
    }

    if (isFileAvailable) {
      final bool success = await FilePicker.openFile(filePath);
      if (!success && mounted) {
        _showErrorDialog(context, 'Failed to open file');
      }
    }
  }

  void _showErrorDialog(BuildContext context, String message) {
    ChatLocalizations chatLocal = ChatLocalizations.of(context);
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(chatLocal.error),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(chatLocal.confirm),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFileContent(SemanticColorScheme colorsTheme) {
    final String fileName = (widget.message.messagePayload as FileMessagePayload?)?.fileName ?? '';
    final int fileSize = (widget.message.messagePayload as FileMessagePayload?)?.fileSize ?? 0;
    final String? filePath = (widget.message.messagePayload as FileMessagePayload?)?.filePath;
    final String? fileExt = _getFileExtension(fileName);

    final bool isFileAvailable = filePath != null && filePath.isNotEmpty && File(filePath).existsSync();

    final typeIcon = Image.asset(
      'chat_assets/icon/${FileMessageWidget.fileTypeAssetName(fileExt)}',
      package: 'tencent_chat_uikit',
      width: 40,
      height: 40,
      fit: BoxFit.contain,
    );
    final typeTile = SizedBox(
      width: 40,
      height: 40,
      child: _isDownloading
          ? Stack(
              alignment: Alignment.center,
              children: [
                typeIcon,
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(colorsTheme.textColorButton),
                  ),
                ),
              ],
            )
          : typeIcon,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        typeTile,
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                fileName,
                style: FontScheme.fontSubBody.copyWith(
                  color: colorsTheme.textColorPrimary,
                  height: 22 / 16,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Text(
                _isDownloading
                    ? 'Downloading...'
                    : !isFileAvailable
                        ? 'Tap to download'
                        : _formatFileSize(fileSize),
                style: FontScheme.fontCaption.copyWith(
                  color: colorsTheme.textColorTertiary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatFileSize(int bytes) => FileMessageWidget.formatFileSize(bytes);

  String? _getFileExtension(String? fileName) => FileMessageWidget.fileExtension(fileName);

  Color _getBubbleColor(SemanticColorScheme colorsTheme) {
    if (widget.bubbleColor != null) return widget.bubbleColor!;
    return colorsTheme.bgColorBubbleReciprocal;
  }

  ShapeDecoration _getBubbleDecoration(SemanticColorScheme colors) => MessageUtil.bubbleDecoration(
        color: _getBubbleColor(colors),
        alignment: widget.config.alignment,
        isSelf: widget.isSelf,
        radius: widget.config.textBubbleCornerRadius,
        showTail: !widget.isInMergedDetailView,
      );
}
