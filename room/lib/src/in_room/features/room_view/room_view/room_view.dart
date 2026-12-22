import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_view/room_view/room_layout_template.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_view/room_view/room_view_gallery_layout.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_view/room_view/room_view_speaker_layout.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_view/room_view/room_view_stream.dart';

export 'room_layout_template.dart';

class RoomView extends StatefulWidget {
  const RoomView({
    super.key,
    this.layout = RoomLayoutTemplate.grid,
    this.onTap,
  });

  final RoomLayoutTemplate layout;

  final VoidCallback? onTap;

  @override
  State<RoomView> createState() => _RoomViewState();
}

class _RoomViewState extends State<RoomView> {
  late final RoomParticipantState _participants;
  late final Listenable _participantChanges;
  final _tileKeys = <String, GlobalKey>{};
  List<ParticipantStream> _streams = const [];

  String? _screenUserID;

  String? _selectedStreamID;

  int _galleryPage = 0;
  bool _isRightListCollapsed = false;

  @override
  void initState() {
    super.initState();
    final roomID = RoomStore.shared.state.currentRoom.value?.roomID ?? '';
    _participants = RoomParticipantStore.create(roomID).state;
    _participantChanges = Listenable.merge([
      _participants.participantList,
      _participants.participantWithScreen,
    ]);
    _screenUserID = _participants.participantWithScreen.value?.userID;
    _streams = _buildStreams();
    _participantChanges.addListener(_onParticipantsChanged);
  }

  @override
  void dispose() {
    _participantChanges.removeListener(_onParticipantsChanged);
    super.dispose();
  }

  void _onParticipantsChanged() {
    final screenUserID = _participants.participantWithScreen.value?.userID;
    final streams = _buildStreams();
    setState(() {
      _selectedStreamID = stageSelectionAfterChange(
        selectedStreamID: _selectedStreamID,
        previousScreenUserID: _screenUserID,
        screenUserID: screenUserID,
        streams: streams,
      );
      _screenUserID = screenUserID;
      _streams = streams;
    });
  }

  List<ParticipantStream> _buildStreams() {
    final streams = participantStreams(
      participants: _participants.participantList.value,
      screenParticipant: _participants.participantWithScreen.value,
      tileGlobalKeyFor: (streamID) =>
          _tileKeys.putIfAbsent(streamID, GlobalKey.new),
    );
    final shownIDs = {for (final stream in streams) stream.streamID};
    _tileKeys.removeWhere((streamID, _) => !shownIDs.contains(streamID));
    return streams;
  }

  void _selectStage(ParticipantStream stream) {
    if (_selectedStreamID != stream.streamID) {
      setState(() => _selectedStreamID = stream.streamID);
    }
  }

  void _setRightListCollapsed(bool collapsed) {
    if (_isRightListCollapsed != collapsed) {
      setState(() => _isRightListCollapsed = collapsed);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (RoomKitTheme.of(context).isMobile) {
      return RoomViewGalleryMobileLayout(
        streams: _streams,
        onTap: widget.onTap,
      );
    }
    if (widget.layout == RoomLayoutTemplate.grid) {
      return RoomViewGalleryLayout(
        streams: _streams,
        initialPage: _galleryPage,
        onPageChanged: (page) => _galleryPage = page,
      );
    }
    if (_streams.isEmpty) {
      return const SizedBox.expand();
    }
    final stage = speakerStage(
      streams: _streams,
      selectedStreamID: _selectedStreamID,
    );
    return RoomViewSpeakerLayout(
      layout: widget.layout,
      mainStream: stage.main,
      otherStreams: stage.others,
      onStageSelected: _selectStage,
      isRightListCollapsed: _isRightListCollapsed,
      onRightListCollapsedChanged: _setRightListCollapsed,
    );
  }
}
