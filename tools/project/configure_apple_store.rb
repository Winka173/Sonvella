#!/usr/bin/env ruby
# Enable the store-managed downloader in a local Xcode checkout.
require 'fileutils'
require 'json'
require 'pathname'
require 'xcodeproj'

platform, inputs, app_group = ARGV
abort 'Usage: configure_apple_store.rb ios|macos <pack-plan-directory> <registered-app-group>' unless
  %w[ios macos].include?(platform) && inputs && app_group&.match?(/\Agroup\.[A-Za-z0-9.-]+\z/)
root = Pathname.new(__dir__).join('../..').realpath
plan = Pathname.new(inputs).realpath
abort 'Use generated pack inputs under build/' unless
  plan.to_s.start_with?(root.join('build').to_s + File::SEPARATOR)
catalog_path = plan.join('apple/base/store-catalog.json')
catalog = JSON.parse(catalog_path.read)
abort 'Invalid store catalog' unless catalog['schema'] == 2 && %w[development store].include?(catalog['mode'])

folder = root.join(platform)
project = Xcodeproj::Project.open(folder.join('Runner.xcodeproj'))
runner = project.targets.find { |target| target.name == 'Runner' }
abort 'Runner target is missing' unless runner
group = project.main_group.find_subpath('StoreDownloader', true)
extension = project.targets.find { |target| target.name == 'StoreDownloader' }
extension ||= project.new_target(:app_extension, 'StoreDownloader', platform == 'ios' ? :ios : :osx, '26.0')
extension.product_type = 'com.apple.product-type.extensionkit-extension'
group.set_source_tree('SOURCE_ROOT')
group.path = '../ios/StoreDownloader'
source = group.files.find { |file| file.path == 'StoreDownloader.swift' } || group.new_file('StoreDownloader.swift')
extension.source_build_phase.add_file_reference(source, true)

generated = folder.join('StoreHosted')
generated.mkpath
app_plist = folder.join('Runner/Info.plist')
info = Xcodeproj::Plist.read_from_path(app_plist)
info.merge!('BAAppGroupID' => app_group, 'BAHasManagedAssetPacks' => true, 'BAUsesAppleHosting' => true)
info['SonvellaCatalogUpdates'] = catalog['appleCatalogUpdates'] == true
Xcodeproj::Plist.write_to_path(info, app_plist)
extension_plist = {
  'CFBundleDisplayName' => 'Sonvella Downloads',
  'CFBundleShortVersionString' => '$(MARKETING_VERSION)',
  'CFBundleVersion' => '$(CURRENT_PROJECT_VERSION)',
  'EXAppExtensionAttributes' => {'EXExtensionPointIdentifier' => 'com.apple.background-asset-downloader-extension'},
}
Xcodeproj::Plist.write_to_path(extension_plist, generated.join('Downloader-Info.plist'))
group_key = 'com.apple.security.application-groups'
entitlements = { group_key => [app_group] }
entitlements['com.apple.security.app-sandbox'] = true if platform == 'macos'
Xcodeproj::Plist.write_to_path(entitlements, generated.join('Downloader.entitlements'))

# The downloader must carry the app's version and build number, which `flutter build ipa
# --build-number` sets through Flutter's generated xcconfig; a fixed copy would mismatch the app.
flutter_xcconfig = project.files.find { |file| file.path.to_s.end_with?('Generated.xcconfig') }
abort 'Flutter Generated.xcconfig is not referenced by the Xcode project' unless flutter_xcconfig
extension.build_configurations.each do |configuration|
  configuration.base_configuration_reference = flutter_xcconfig
  configuration.build_settings.merge!(
    'PRODUCT_BUNDLE_IDENTIFIER' => 'studio.sonvella.sonvella.StoreDownloader',
    'CODE_SIGN_STYLE' => 'Automatic',
    'CODE_SIGN_ENTITLEMENTS' => 'StoreHosted/Downloader.entitlements',
    'INFOPLIST_FILE' => 'StoreHosted/Downloader-Info.plist',
    'GENERATE_INFOPLIST_FILE' => 'YES',
    'APPLICATION_EXTENSION_API_ONLY' => 'YES',
    'SKIP_INSTALL' => 'YES',
    'MARKETING_VERSION' => '$(FLUTTER_BUILD_NAME)',
    'CURRENT_PROJECT_VERSION' => '$(FLUTTER_BUILD_NUMBER)',
    'SWIFT_VERSION' => '5.0',
    # Xcode 27 leaves PRODUCT_NAME empty for a new ExtensionKit target (the product becomes
    # ".appex"); sign with the Runner's team so automatic signing works without Xcode's UI.
    'PRODUCT_NAME' => '$(TARGET_NAME)',
  )
  team = runner.build_configurations.find { |c| c.name == configuration.name }&.build_settings&.dig('DEVELOPMENT_TEAM')
  configuration.build_settings['DEVELOPMENT_TEAM'] = team if team
end

runner.build_configurations.each do |configuration|
  path = configuration.build_settings['CODE_SIGN_ENTITLEMENTS']
  previous = path && folder.join(path)
  values = previous&.file? ? Xcodeproj::Plist.read_from_path(previous) : {}
  values[group_key] = (Array(values[group_key]) + [app_group]).uniq
  destination = "StoreHosted/Runner-#{configuration.name}.entitlements"
  Xcodeproj::Plist.write_to_path(values, folder.join(destination))
  configuration.build_settings['CODE_SIGN_ENTITLEMENTS'] = destination
end
runner.add_dependency(extension) unless runner.dependencies.any? { |dependency| dependency.target == extension }
embed = runner.copy_files_build_phases.find { |phase| phase.name == 'Embed Sonvella Downloader' }
embed ||= runner.new_copy_files_build_phase('Embed Sonvella Downloader')
embed.dst_subfolder_spec = '16'
embed.dst_path = '$(EXTENSIONS_FOLDER_PATH)'
embed.add_file_reference(extension.product_reference, true).settings = {'ATTRIBUTES' => ['RemoveHeadersOnCopy']}

FileUtils.cp(catalog_path, generated.join('store-catalog.json'))
phase = runner.shell_script_build_phases.find { |item| item.name == 'Copy Sonvella Store Catalog' }
phase ||= runner.new_shell_script_build_phase('Copy Sonvella Store Catalog')
phase.input_paths = ['$(SRCROOT)/StoreHosted/store-catalog.json']
phase.output_paths = ['$(TARGET_BUILD_DIR)/$(UNLOCALIZED_RESOURCES_FOLDER_PATH)/store-catalog.json']
guard_script = catalog['mode'] == 'development' ? '[ "$CONFIGURATION" = Debug ] || exit 1' : ':'
phase.shell_script = <<~SH
  set -eu
  #{guard_script}
  mkdir -p "$(dirname "$SCRIPT_OUTPUT_FILE_0")"
  cp "$SCRIPT_INPUT_FILE_0" "$SCRIPT_OUTPUT_FILE_0"
SH
# Both phases must run before Flutter's 'Thin Binary' script, or Xcode reports a build cycle.
thin = runner.build_phases.find { |item| item.respond_to?(:name) && item.name == 'Thin Binary' }
if thin
  [embed, phase].each do |item|
    runner.build_phases.delete(item)
    runner.build_phases.insert(runner.build_phases.index(thin), item)
  end
end
project.save
puts "Configured #{platform} Runner and StoreDownloader. Select the same signing team for both targets in Xcode."
