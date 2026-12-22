Pod::Spec.new do |s|
  s.name             = 'tencent_conference_uikit'
  s.version          = '5.4.0'
  s.summary          = 'Tencent Cloud TUIRoomKit iOS plugin.'
  s.description      = <<-DESC
Tencent Cloud TUIRoomKit iOS plugin for ReplayKit screen share launching and screen wake lock.
                       DESC
  s.homepage         = 'https://trtc.io'
  s.license          = { :type => 'MIT', :file => '../LICENSE' }
  s.author           = { 'Tencent' => 'info@trtc.io' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'Flutter'
  s.frameworks       = ['ReplayKit', 'UIKit']
  s.platform         = :ios, '12.0'
  s.pod_target_xcconfig = {
    'DEFINES_MODULE' => 'YES',
    'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386',
  }
  s.swift_version    = '5.0'
end
