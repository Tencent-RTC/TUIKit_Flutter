import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

class ParticipantStream {
  const ParticipantStream({
    required this.participant,
    required this.type,
    required this.streamID,
    required this.tileGlobalKey,
  });

  final RoomParticipant participant;
  final VideoStreamType type;

  final String streamID;

  final GlobalKey tileGlobalKey;
}

List<ParticipantStream> participantStreams({
  required List<RoomParticipant> participants,
  required RoomParticipant? screenParticipant,
  required GlobalKey Function(String streamID) tileGlobalKeyFor,
}) {
  ParticipantStream stream(RoomParticipant participant, VideoStreamType type) {
    final streamID = '${type.name}:${participant.userID}';
    return ParticipantStream(
      participant: participant,
      type: type,
      streamID: streamID,
      tileGlobalKey: tileGlobalKeyFor(streamID),
    );
  }

  return [
    if (screenParticipant != null)
      stream(screenParticipant, VideoStreamType.screen),
    for (final participant in participants)
      stream(participant, VideoStreamType.camera),
  ];
}

class SpeakerStage {
  const SpeakerStage({required this.main, required this.others});

  final ParticipantStream main;
  final List<ParticipantStream> others;
}

SpeakerStage speakerStage({
  required List<ParticipantStream> streams,
  required String? selectedStreamID,
}) {
  var mainIndex = 0;
  if (selectedStreamID != null) {
    final index = streams.indexWhere(
      (stream) => stream.streamID == selectedStreamID,
    );
    if (index >= 0) {
      mainIndex = index;
    }
  }
  return SpeakerStage(
    main: streams[mainIndex],
    others: [
      for (var index = 0; index < streams.length; index++)
        if (index != mainIndex) streams[index],
    ],
  );
}

String? stageSelectionAfterChange({
  required String? selectedStreamID,
  required String? previousScreenUserID,
  required String? screenUserID,
  required List<ParticipantStream> streams,
}) {
  if (selectedStreamID == null) {
    return null;
  }
  if (screenUserID != null && screenUserID != previousScreenUserID) {
    return null;
  }
  final isStillShown = streams.any(
    (stream) => stream.streamID == selectedStreamID,
  );
  return isStillShown ? selectedStreamID : null;
}

const mobileGalleryPageSize = 6;

int mobileGalleryPageCount(List<ParticipantStream> streams) {
  final screenPages = streams.any(_isScreen) ? 1 : 0;
  final cameraCount = streams.where((stream) => !_isScreen(stream)).length;
  final participantPages = (cameraCount / mobileGalleryPageSize).ceil();
  return math.max(1, screenPages + participantPages);
}

List<ParticipantStream> mobileGalleryPageStreams({
  required List<ParticipantStream> streams,
  required int pageIndex,
}) {
  final screenStreams = streams.where(_isScreen).toList(growable: false);
  if (screenStreams.isNotEmpty && pageIndex == 0) {
    return screenStreams;
  }
  final cameraStreams = streams.where((stream) => !_isScreen(stream)).toList();
  final participantPageIndex = pageIndex - screenStreams.length;
  final firstShownIndex = math.max(
    0,
    math.min(
      participantPageIndex * mobileGalleryPageSize,
      cameraStreams.length - mobileGalleryPageSize,
    ),
  );
  return cameraStreams
      .skip(firstShownIndex)
      .take(mobileGalleryPageSize)
      .toList(growable: false);
}

bool _isScreen(ParticipantStream stream) =>
    stream.type == VideoStreamType.screen;
