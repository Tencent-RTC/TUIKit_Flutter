Pod::Spec.new do |s|
  s.name             = 'tencent_live_uikit'
  s.version          = '0.0.1'
  s.summary          = 'TUILiveKit Flutter 组件库的 iOS 承载层。'
  s.description      = <<-DESC
封装 Live 所需系统能力与 MP4 特效授权。
                       DESC
  s.homepage         = 'https://trtc.io/'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Tencent' => 'trtc@tencent.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'tencent_live_uikit/Sources/**/*.swift'
  s.static_framework = true
  s.dependency 'Flutter'
  # MP4 gifts use TencentEffect authorization.
  s.dependency 'TencentEffect_S1-07', '4.3.0.25'
  s.dependency 'TXLiteAVSDK_Professional'
  s.platform = :ios, '12.0'

  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'
end
