import ReplayKit
import TXLiteAVSDK_ReplayKitExt

private let appGroup = "group.com.tencent.trtc.tencentConferenceUikitExample"

class SampleHandler: RPBroadcastSampleHandler, TXReplayKitExtDelegate {
  override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
    TXReplayKitExt.sharedInstance().setup(withAppGroup: appGroup, delegate: self)
  }

  override func broadcastPaused() {
    TXReplayKitExt.sharedInstance().broadcastPaused()
  }

  override func broadcastResumed() {
    TXReplayKitExt.sharedInstance().broadcastResumed()
  }

  override func broadcastFinished() {
    TXReplayKitExt.sharedInstance().broadcastFinished()
  }

  override func processSampleBuffer(
    _ sampleBuffer: CMSampleBuffer,
    with sampleBufferType: RPSampleBufferType
  ) {
    TXReplayKitExt.sharedInstance().send(sampleBuffer, with: sampleBufferType)
  }

  func broadcastFinished(_ broadcast: TXReplayKitExt, reason: TXReplayKitExtReason) {
    _ = perform(
      #selector(RPBroadcastSampleHandler.finishBroadcastWithError(_:)),
      with: nil
    )
  }
}
