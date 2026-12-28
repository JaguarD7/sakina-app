#!/usr/bin/env ruby
# Idempotently adds the SakinaWidget (WidgetKit) app extension target to ios/Runner.xcodeproj.
# Runs on macOS CI with the `xcodeproj` gem so project.pbxproj UUIDs are always 100% valid.

require 'xcodeproj'

project_path = File.expand_path('Runner.xcodeproj', __dir__)
project = Xcodeproj::Project.open(project_path)

pubspec = File.read(File.expand_path('../pubspec.yaml', __dir__))
version_match = pubspec.match(/^version:\s*([0-9.]+)\+([0-9]+)/)
marketing_version = version_match ? version_match[1] : '2.6.0'
build_number = version_match ? version_match[2] : '22'

target_name = 'SakinaWidget'
runner = project.targets.find { |t| t.name == 'Runner' }
raise 'Runner target not found!' unless runner

# Attach App Group entitlements to Runner target
runner.build_configurations.each do |config|
  config.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements'
end

existing = project.targets.find { |t| t.name == target_name }
if existing
  puts "#{target_name} target already exists — updating version to #{marketing_version} (#{build_number})."
  existing.build_configurations.each do |config|
    config.build_settings['MARKETING_VERSION'] = marketing_version
    config.build_settings['CURRENT_PROJECT_VERSION'] = build_number
  end
  project.save
  exit 0
end

puts "Adding #{target_name} WidgetKit extension target (#{marketing_version}+#{build_number})..."

ext_target = project.new_target(:app_extension, target_name, :ios, '15.0')
ext_target.product_name = target_name

group = project.main_group.find_subpath(target_name, true)
group.set_source_tree('<group>')
group.set_path(target_name)

swift_ref = group.new_file('SakinaWidget.swift')
plist_ref = group.new_file('Info.plist')
ent_ref = group.new_file('SakinaWidget.entitlements')

# Ensure Xcode does not copy Info.plist or entitlements as resources
ext_target.add_file_references([swift_ref])
plist_ref.include_in_index = '1'
ent_ref.include_in_index = '1'

# Link system frameworks
ext_target.add_system_framework('WidgetKit')
ext_target.add_system_framework('SwiftUI')

ext_target.build_configurations.each do |config|
  s = config.build_settings
  s['PRODUCT_BUNDLE_IDENTIFIER'] = 'com.sakina.app.sakina.SakinaWidget'
  s['PRODUCT_NAME'] = '$(TARGET_NAME)'
  s['INFOPLIST_FILE'] = 'SakinaWidget/Info.plist'
  s['GENERATE_INFOPLIST_FILE'] = 'NO'
  s['CODE_SIGN_ENTITLEMENTS'] = 'SakinaWidget/SakinaWidget.entitlements'
  s['CODE_SIGN_STYLE'] = 'Automatic'
  s['IPHONEOS_DEPLOYMENT_TARGET'] = '15.0'
  s['SWIFT_VERSION'] = '5.0'
  s['TARGETED_DEVICE_FAMILY'] = '1,2'
  s['MARKETING_VERSION'] = marketing_version
  s['CURRENT_PROJECT_VERSION'] = build_number
  s['SKIP_INSTALL'] = 'YES'
  s['APPLICATION_EXTENSION_API_ONLY'] = 'YES'
  s['LD_RUNPATH_SEARCH_PATHS'] = ['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks']
  s['SWIFT_OPTIMIZATION_LEVEL'] = config.name == 'Debug' ? '-Onone' : '-O'
  s['ENABLE_BITCODE'] = 'NO'
end

# Add target dependency & Embed Foundation Extensions build phase to Runner
runner.add_dependency(ext_target)

embed_phase = runner.copy_files_build_phases.find { |p| p.name == 'Embed Foundation Extensions' }
unless embed_phase
  embed_phase = runner.new_copy_files_build_phase('Embed Foundation Extensions')
  embed_phase.dst_subfolder_spec = '13' # PlugIns
end
build_file = embed_phase.add_file_reference(ext_target.product_reference)
build_file.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }

# Prevent Xcode 15+ cyclic dependency: move "Embed Foundation Extensions" BEFORE "Thin Binary".
thin_phase = runner.build_phases.find { |p| p.respond_to?(:name) && p.name == 'Thin Binary' }
if thin_phase
  runner.build_phases.delete(embed_phase)
  thin_idx = runner.build_phases.index(thin_phase)
  runner.build_phases.insert(thin_idx, embed_phase)
  puts "Moved 'Embed Foundation Extensions' before 'Thin Binary' (index #{thin_idx})."
end

# Ensure widget target builds cleanly inside Runner scheme
project.save
puts "Successfully attached #{target_name} extension to Runner.xcodeproj!"
