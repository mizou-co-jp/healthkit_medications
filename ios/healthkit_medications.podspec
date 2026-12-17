#
# Run `pod lib lint healthkit_medications.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'healthkit_medications'
  s.version          = '0.1.0'
  s.summary          = 'Read-only Flutter access to the iOS 26 HealthKit Medications API.'
  s.description      = <<-DESC
Read-only Flutter access to the iOS 26 HealthKit Medications API
(HKUserAnnotatedMedication and HKMedicationDoseEvent).
                       DESC
  s.homepage         = 'https://github.com/mizou-co-jp/healthkit_medications'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'mizou' => 'https://github.com/mizou-co-jp' }
  s.source           = { :path => '.' }
  s.source_files = 'healthkit_medications/Sources/healthkit_medications/**/*.swift'
  s.dependency 'Flutter'
  s.frameworks = 'HealthKit'
  # Links on iOS 15; the medications API itself is used only on iOS 26 and later.
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.9'

  s.resource_bundles = {'healthkit_medications_privacy' => ['healthkit_medications/Sources/healthkit_medications/PrivacyInfo.xcprivacy']}
end
