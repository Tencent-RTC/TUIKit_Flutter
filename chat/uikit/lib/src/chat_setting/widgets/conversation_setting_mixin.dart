import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart' hide AlertDialog;
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';

import '../../common/language/gen/chat_localizations.dart';
import '../../common/utils/chat_background_store.dart';
import 'chat_background_picker.dart';
import 'setting_widgets.dart';

/// State and rows shared by the C2C and group chat setting pages: do not
/// disturb, pin, chat background and the section layout.
mixin ConversationSettingMixin<T extends StatefulWidget> on State<T> {
  String get conversationID;

  ConversationListStore get conversationListStore;

  bool isNotDisturb = false;
  bool isPinned = false;
  String? chatBackgroundImageUri;

  Future<void> loadChatBackground() async {
    final imageUri = await ChatBackgroundStore.shared.load(conversationID);
    if (!mounted) return;
    setState(() => chatBackgroundImageUri = imageUri);
  }

  Future<void> _onChatBackgroundTap() async {
    final changed = await ChatBackgroundPicker.show(context, conversationID: conversationID);
    if (!changed || !mounted) return;
    setState(() => chatBackgroundImageUri = ChatBackgroundStore.shared.peek(conversationID));
  }

  Future<void> loadConversationInfo() async {
    final result = await conversationListStore.getConversationInfo(conversationID: conversationID);
    if (result.isSuccess && result.conversationInfo != null && mounted) {
      final conv = result.conversationInfo!;
      setState(() {
        isPinned = conv.isPinned;
        isNotDisturb = conv.receiveOption != ReceiveMessageOption.receive;
      });
    }
  }

  Widget buildDoNotDisturbRow() {
    return SettingWidgets.buildSettingRow(
      context: context,
      title: ChatLocalizations.of(context).doNotDisturb,
      value: isNotDisturb,
      onChanged: (value) async {
        final result = await conversationListStore.setReceiveMessageOpt(
          conversationID: conversationID,
          opt: value ? ReceiveMessageOption.notNotify : ReceiveMessageOption.receive,
        );
        if (result.errorCode == 0) {
          setState(() => isNotDisturb = value);
        }
      },
    );
  }

  Widget buildPinRow() {
    return SettingWidgets.buildSettingRow(
      context: context,
      title: ChatLocalizations.of(context).pin,
      value: isPinned,
      onChanged: (value) async {
        final result = await conversationListStore.pinConversation(conversationID: conversationID, pin: value);
        if (result.errorCode == 0) {
          setState(() => isPinned = value);
        }
      },
    );
  }

  Widget buildChatBackground() {
    final chatLocale = ChatLocalizations.of(context);
    return SettingWidgets.buildSettingGroup(
      context: context,
      children: [
        SettingWidgets.buildNavigationRow(
          context: context,
          title: chatLocale.chatBackground,
          value: chatBackgroundImageUri == null ? chatLocale.chatBackgroundDefault : chatLocale.chatBackgroundCustom,
          onTap: _onChatBackgroundTap,
        ),
      ],
    );
  }

  /// Turns a list of (nullable) setting cards into a scrollable column where
  /// every card is a white block separated from its neighbours by a gray gap
  /// (the page background showing through). The first card sits right under the
  /// AppBar with only a 1px seam; the remaining cards are separated by 10px.
  /// Null cards (hidden by permissions) are skipped so no double gaps appear.
  List<Widget> withSectionGaps(List<Widget?> sections) {
    final visible = sections.whereType<Widget>().toList();
    final result = <Widget>[];
    for (var i = 0; i < visible.length; i++) {
      if (i > 0) result.add(SizedBox(height: MetricsScheme.groupGap));
      result.add(visible[i]);
    }
    result.add(const SizedBox(height: 28));
    return result;
  }

  void showConfirmDialog({
    required String content,
    required VoidCallback onConfirm,
    String? confirmText,
  }) {
    final locale = ChatLocalizations.of(context);
    AtomicAlertDialog.showWithConfig(
      context,
      config: AlertDialogConfig(
        content: content,
        cancelConfig: ButtonConfig(text: locale.cancel),
        confirmConfig: ButtonConfig(
          text: confirmText ?? locale.confirm,
          type: TextColorPreset.red,
          onClick: onConfirm,
        ),
      ),
    );
  }
}
