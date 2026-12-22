import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart' hide IconButton;
import 'package:tencent_cloud_chat_sdk/native_im/bindings/native_imsdk_bindings_generated.dart';
import '../../common/language/gen/chat_localizations.dart';
import '../widgets/add_contact_widgets.dart';

class AddFriend extends StatefulWidget {
  final ContactInfo? contactInfo;

  const AddFriend({super.key, this.contactInfo});

  @override
  State<AddFriend> createState() => _AddFriendState();
}

class _AddFriendState extends State<AddFriend> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _remarkController = TextEditingController();
  final TextEditingController _verificationController = TextEditingController();
  final ContactStore _contactStore = ContactStore.shared;
  ContactInfo? _searchResult;
  bool _showAddFriendDetail = false;

  late SemanticColorScheme colorsTheme;
  late ChatLocalizations chatLocale;

  @override
  void initState() {
    super.initState();
    if (widget.contactInfo != null) {
      _showAddFriendDetail = true;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorsTheme = BaseThemeProvider.colorsOf(context);
    chatLocale = ChatLocalizations.of(context);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _remarkController.dispose();
    _verificationController.dispose();
    super.dispose();
  }

  void _searchUser() async {
    final userId = _searchController.text.trim();
    if (userId.isEmpty) return;

    setState(() {
      _searchResult = null;
      _showAddFriendDetail = false;
    });

    final handler = await _contactStore.getContactInfo(userIDList: [userId]);
    if (handler.isSuccess && handler.contactInfoList.isNotEmpty) {
      setState(() {
        _searchResult = handler.contactInfoList.first;
      });
    } else {
      if (mounted) {
        Toast.error(context, '${handler.errorMessage}');
      }
    }
  }

  void _onUserCardTapped() {
    if (_searchResult == null) return;

    if (_searchResult!.isFriend == true) {
      Toast.info(context, chatLocale.alreadyFriend);
    } else {
      setState(() {
        _showAddFriendDetail = true;
        _remarkController.clear();
      });
    }
  }

  void _sendAddFriendRequest() async {
    if (widget.contactInfo == null && _searchResult == null) return;
    final remark = _remarkController.text.trim();
    final result = await _contactStore.addFriend(
      userID: widget.contactInfo != null ? widget.contactInfo!.userID : _searchResult!.userID,
      remark: remark.isEmpty ? null : remark,
      addWording: _verificationController.text.trim(),
    );

    if (mounted) {
      if (result.errorCode == 0) {
        Toast.success(context, chatLocale.contactAddedSuccessfully);
        Navigator.pop(context);
      } else {
        if (result.errorCode == TIMErrCode.ERR_SVR_FRIENDSHIP_ALLOW_TYPE_NEED_CONFIRM.value) {
          Toast.info(context, chatLocale.waitAgreeFriend);
        } else if (result.errorCode == TIMErrCode.ERR_SVR_FRIENDSHIP_ALLOW_TYPE_DENY_ANY.value) {
          Toast.error(context, chatLocale.forbidAddFriend);
        } else if (result.errorCode == TIMErrCode.ERR_SVR_FRIENDSHIP_IN_PEER_BLACKLIST.value) {
          Toast.error(context, chatLocale.setInBlacklist);
        } else if (result.errorCode == TIMErrCode.ERR_SVR_FRIENDSHIP_IN_SELF_BLACKLIST.value) {
          Toast.error(context, chatLocale.inBlacklist);
        } else if (result.errorCode == TIMErrCode.ERR_SVR_FRIENDSHIP_PEER_FRIEND_LIMIT.value) {
          Toast.error(context, chatLocale.otherFriendLimit);
        } else if (result.errorCode == TIMErrCode.ERR_SVR_FRIENDSHIP_COUNT_LIMIT.value) {
          Toast.error(context, chatLocale.friendLimit);
        } else if (result.errorCode == TIMErrCode.ERR_SVR_FRIENDSHIP_INVALID_SDKAPPID.value) {
          Toast.error(context, chatLocale.userNotExist);
        } else {
          Toast.error(context, result.errorMessage ?? '');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: colorsTheme.bgColorDefault,
      appBar: AppBar(
        backgroundColor: colorsTheme.bgColorDefault,
        surfaceTintColor: colorsTheme.clearColor,
        toolbarHeight: MetricsScheme.navBarH,
        title: Text(
          chatLocale.addContact,
          style: FontScheme.fontNavTitle.copyWith(color: colorsTheme.textColorPrimary),
        ),
        centerTitle: true,
        scrolledUnderElevation: 0,
        leading: IconButton.buttonContent(
          content: IconOnlyContent(ChatNavBackIcon(color: colorsTheme.textColorPrimary)),
          type: ButtonType.noBorder,
          size: ButtonSize.l,
          onClick: () {
            if (_showAddFriendDetail && widget.contactInfo == null) {
              setState(() {
                _showAddFriendDetail = false;
              });
            } else {
              Navigator.pop(context);
            }
          },
        ),
      ),
      body: _showAddFriendDetail ? _buildAddFriendDetail() : _buildSearchInterface(),
    );
  }

  Widget _buildSearchInterface() {
    final result = _searchResult;
    return AddContactSearchView(
      controller: _searchController,
      hintText: chatLocale.userID,
      onSearch: _searchUser,
      emptyText: chatLocale.searchUserID,
      result: result == null
          ? null
          : AddContactResultCard(
              name: result.nickname ?? '',
              avatarURL: result.avatarURL,
              idLabel: chatLocale.userID,
              id: result.userID,
              onTap: _onUserCardTapped,
            ),
    );
  }

  Widget _buildAddFriendDetail() {
    final contact = widget.contactInfo ?? _searchResult;
    if (contact == null) return const SizedBox();

    return AddContactDetailView(
      name: contact.nickname ?? '',
      avatarURL: contact.avatarURL,
      infoLines: ['${chatLocale.userID}：${contact.userID}', '${chatLocale.signature}：'],
      verificationController: _verificationController,
      extraFields: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Text(
                chatLocale.profileRemark,
                style: FontScheme.fontSubBody.copyWith(
                  color: colorsTheme.textColorPrimary,
                ),
              ),
              const Spacer(),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _remarkController,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: chatLocale.profileRemark,
                    hintStyle: FontScheme.fontSubBody.copyWith(color: colorsTheme.textColorTertiary),
                  ),
                  style: FontScheme.fontSubBody.copyWith(
                    color: colorsTheme.textColorPrimary,
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          height: 1,
          color: colorsTheme.shadowColor,
        ),
        const SizedBox(height: 20),
      ],
      onSend: _sendAddFriendRequest,
    );
  }
}