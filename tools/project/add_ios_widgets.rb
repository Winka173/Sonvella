#!/usr/bin/env ruby
# Adds the SonvellaWidgets WidgetKit extension (home-screen and lock-screen
# player widgets, sleep-timer Live Activity) to ios/Runner.xcodeproj and gives
# Runner the shared App Group. Idempotent; its output is committed.
#   ruby tools/project/add_ios_widgets.rb
require 'pathname'
require 'xcodeproj'

ROOT = Pathname.new(__dir__).join('../..').realpath
NAME = 'SonvellaWidgets'
BUNDLE = 'studio.sonvella.sonvella.SonvellaWidgets'
TEAM = '69TBX2U2XS'
SHARED = %w[PlayerWidgetShared.swift PlayerIntents.swift].freeze

project = Xcodeproj::Project.open(ROOT.join('ios/Runner.xcodeproj'))
runner = project.targets.find { |target| target.name == 'Runner' } or abort 'Runner target is missing'

group = project.main_group[NAME] || project.main_group.new_group(NAME, NAME)
def file_in(group, path)
  group.files.find { |file| file.path == path } || group.new_reference(path)
end

extension = project.targets.find { |target| target.name == NAME }
extension ||= project.new_target(:app_extension, NAME, :ios, '17.0')

sources = %w[SonvellaWidgets.swift] + SHARED
sources.each do |path|
  reference = file_in(group, path)
  extension.source_build_phase.add_file_reference(reference, true)
end
SHARED.each { |path| runner.source_build_phase.add_file_reference(file_in(group, path), true) }
%w[Info.plist SonvellaWidgets.entitlements].each { |path| file_in(group, path) }

# The display face, registered once in assets/fonts.
fonts = project.main_group['Fonts'] || project.main_group.new_group('Fonts', '../assets/fonts')
font = fonts.files.find { |file| file.path == 'Spectral-Light.ttf' } || fonts.new_reference('Spectral-Light.ttf')
extension.resources_build_phase.add_file_reference(font, true)

runner_group = project.main_group['Runner'] or abort 'Runner group is missing'
%w[PlayerWidgetBridge.swift].each do |path|
  runner.source_build_phase.add_file_reference(file_in(runner_group, path), true)
end
file_in(runner_group, 'Runner.entitlements')

%w[WidgetKit SwiftUI ActivityKit AppIntents].each do |framework|
  extension.add_system_framework(framework)
end

# Debug and Release come with the target; Flutter also builds Profile.
extension.add_build_configuration('Profile', :release) unless
  extension.build_configurations.any? { |configuration| configuration.name == 'Profile' }

generated = project.files.find { |file| file.path.to_s.end_with?('Generated.xcconfig') } or
  abort 'Flutter Generated.xcconfig is not referenced by the Xcode project'
extension.build_configurations.each do |configuration|
  configuration.base_configuration_reference = generated
  configuration.build_settings.merge!(
    'PRODUCT_NAME' => '$(TARGET_NAME)',
    'PRODUCT_BUNDLE_IDENTIFIER' => BUNDLE,
    'INFOPLIST_FILE' => "#{NAME}/Info.plist",
    'GENERATE_INFOPLIST_FILE' => 'NO',
    'CODE_SIGN_ENTITLEMENTS' => "#{NAME}/#{NAME}.entitlements",
    'CODE_SIGN_STYLE' => 'Automatic',
    'DEVELOPMENT_TEAM' => TEAM,
    'IPHONEOS_DEPLOYMENT_TARGET' => '17.0',
    'TARGETED_DEVICE_FAMILY' => '1,2',
    'SWIFT_VERSION' => '5.0',
    'SKIP_INSTALL' => 'YES',
    'APPLICATION_EXTENSION_API_ONLY' => 'YES',
    'LD_RUNPATH_SEARCH_PATHS' => ['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks'],
    'MARKETING_VERSION' => '$(FLUTTER_BUILD_NAME)',
    'CURRENT_PROJECT_VERSION' => '$(FLUTTER_BUILD_NUMBER)',
    'ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME' => '',
    'ASSETCATALOG_COMPILER_WIDGET_BACKGROUND_COLOR_NAME' => '',
  )
end

runner.build_configurations.each do |configuration|
  configuration.build_settings['CODE_SIGN_ENTITLEMENTS'] ||= 'Runner/Runner.entitlements'
end

runner.add_dependency(extension) unless runner.dependencies.any? { |dependency| dependency.target == extension }
embed = runner.copy_files_build_phases.find { |phase| phase.name == 'Embed Foundation Extensions' }
embed ||= runner.new_copy_files_build_phase('Embed Foundation Extensions')
embed.dst_subfolder_spec = '13' # PlugIns
embed.dst_path = ''
unless embed.files_references.include?(extension.product_reference)
  embed.add_file_reference(extension.product_reference, true).settings = {'ATTRIBUTES' => ['RemoveHeadersOnCopy']}
end
# Embedding after Flutter's "Thin Binary" script makes a build cycle.
thin = runner.build_phases.find { |phase| phase.respond_to?(:name) && phase.name == 'Thin Binary' }
if thin && runner.build_phases.index(embed) > runner.build_phases.index(thin)
  runner.build_phases.delete(embed)
  runner.build_phases.insert(runner.build_phases.index(thin), embed)
end

project.save
puts "#{NAME}: #{extension.source_build_phase.files.count} sources, embedded in Runner."
