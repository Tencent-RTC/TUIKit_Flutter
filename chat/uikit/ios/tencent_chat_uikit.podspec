#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint tencent_chat_uikit.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'tencent_chat_uikit'
  s.version          = '1.0.0'
  s.summary          = 'tencent_chat_uikit is a chat-specific UI library built on top of atomic_x_core.'
  s.description      = <<-DESC
tencent_chat_uikit is a chat-specific UI library built on top of atomic_x_core.
                       DESC
  s.homepage         = 'https://trtc.io'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Tencent Cloud' => 'trtc@tencent.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'tencent_chat_uikit/Sources/tencent_chat_uikit/**/*.swift', 'tencent_chat_uikit/Sources/tencent_chat_uikit_objc/**/*.{h,m}'
  s.exclude_files    = 'tencent_chat_uikit/Sources/tencent_chat_uikit_objc/Vendor/**/*'
  s.dependency 'Flutter'
  s.dependency 'AlbumPicker', '~> 1.0'
  s.dependency 'Masonry'
  s.dependency 'AlbumPickerCore', '~> 1.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'
  s.platform = :ios, '14.0'
  s.resources = 'tencent_chat_uikit/Sources/tencent_chat_uikit/Assets/**/*'
  s.frameworks = 'Photos', 'AVFoundation', 'AudioToolbox', 'UIKit', 'SwiftUI'
end
