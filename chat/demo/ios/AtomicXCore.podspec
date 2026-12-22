Pod::Spec.new do |s|
  s.name = 'AtomicXCore'
  s.version = '5.4.0'
  s.summary = 'Tencent AtomicXCore iOS SDK'
  s.homepage = 'https://github.com/Tencent-RTC/AtomicXCore_SwiftPM'
  s.license = { :type => 'Commercial' }
  s.author = 'Tencent'
  s.source = {
    :http => 'https://liteav.sdk.qcloud.com/app/tuikit/download/release/5.4/AtomicXCore_iOS_5.4.0.108_SDK.zip',
    :sha256 => 'e514f6e572f991e8173db1d1d557d9c3b35c5330a9fba8c91c3d2b29d4c97249'
  }
  s.platform = :ios, '14.0'
  s.vendored_frameworks = 'AtomicXCore.xcframework'
  s.dependency 'TXIMSDK_Plus_iOS_XCFramework', '>= 9.1.7824'
  s.dependency 'TXLiteAVSDK_Professional', '>= 13.5.21355'
  s.frameworks = 'CoreTelephony', 'Foundation', 'SystemConfiguration', 'UIKit'
  s.libraries = 'c++', 'sqlite3'
end
