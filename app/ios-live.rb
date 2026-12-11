# Adds the SetLive widget extension (Live Activity) and the app-side Swift files to the Xcode project.
# Safe to run again: does nothing when the target is already there.
require 'xcodeproj'

path = 'ios/App/App.xcodeproj'
proj = Xcodeproj::Project.open(path)
app = proj.targets.find { |t| t.name == 'App' } or abort('App hedefi bulunamadı')

if proj.targets.any? { |t| t.name == 'SetLive' }
  puts 'SetLive zaten ekli'
  exit 0
end

app_group = proj.main_group['App'] or abort('App grubu bulunamadı')
shared_group = proj.main_group.new_group('Shared', 'Shared')
live_group = proj.main_group.new_group('SetLive', 'SetLive')

attrs = shared_group.new_file('SetLiveAttributes.swift')
plugin = app_group.new_file('SetLivePlugin.swift')
main_vc = app_group.new_file('MainViewController.swift')
widget = live_group.new_file('SetLiveWidget.swift')
live_group.new_file('Info.plist')

app.add_file_references([attrs, plugin, main_vc])

ext = proj.new_target(:app_extension, 'SetLive', :ios, '16.2')
ext.add_file_references([attrs, widget])

app_settings = app.build_configurations.first.build_settings
ext.build_configurations.each do |c|
  c.build_settings.merge!(
    'PRODUCT_BUNDLE_IDENTIFIER' => 'com.burakyoruk.setprogramim.SetLive',
    'PRODUCT_NAME' => '$(TARGET_NAME)',
    'INFOPLIST_FILE' => 'SetLive/Info.plist',
    'GENERATE_INFOPLIST_FILE' => 'NO',
    'IPHONEOS_DEPLOYMENT_TARGET' => '16.2',
    'TARGETED_DEVICE_FAMILY' => '1',
    'SWIFT_VERSION' => '5.0',
    'MARKETING_VERSION' => app_settings['MARKETING_VERSION'] || '1.0',
    'CURRENT_PROJECT_VERSION' => app_settings['CURRENT_PROJECT_VERSION'] || '1',
    'CODE_SIGN_STYLE' => 'Automatic',
    'SKIP_INSTALL' => 'YES',
    'APPLICATION_EXTENSION_API_ONLY' => 'YES',
    'LD_RUNPATH_SEARCH_PATHS' => '$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks'
  )
end

app.add_dependency(ext)
embed = app.new_copy_files_build_phase('Embed Foundation Extensions')
embed.symbol_dst_subfolder_spec = :plug_ins
embed.add_file_reference(ext.product_reference).settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }

proj.save
puts 'SetLive hedefi eklendi'
