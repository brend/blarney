#!/usr/bin/env ruby
# frozen_string_literal: true

require 'fileutils'
require 'xcodeproj'

ROOT = File.expand_path('..', __dir__)
PROJECT_PATH = File.join(ROOT, 'Blarney.xcodeproj')

FileUtils.rm_rf(PROJECT_PATH)
project = Xcodeproj::Project.new(PROJECT_PATH)
project.root_object.attributes['LastUpgradeCheck'] = '1600'

project.build_configurations.each do |config|
  config.build_settings['SWIFT_VERSION'] = '6.0'
  config.build_settings['MACOSX_DEPLOYMENT_TARGET'] = '14.0'
end

main_group = project.main_group

core_target = project.new_target(:framework, 'NESTextCore', :osx, '14.0')
definitions_target = project.new_target(:framework, 'NESTextDefinitions', :osx, '14.0')
app_target = project.new_target(:application, 'NESTextApp', :osx, '14.0')
tests_target = project.new_target(:unit_test_bundle, 'NESTextCoreTests', :osx, '14.0')

[
  [core_target, 'com.blarney.NESTextCore', true],
  [definitions_target, 'com.blarney.NESTextDefinitions', true],
  [app_target, 'com.blarney.NESTextApp', false],
  [tests_target, 'com.blarney.NESTextCoreTests', false]
].each do |target, bundle_id, is_framework|
  target.build_configurations.each do |config|
    config.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = bundle_id
    config.build_settings['SWIFT_VERSION'] = '6.0'
    config.build_settings['MACOSX_DEPLOYMENT_TARGET'] = '14.0'
    config.build_settings['GENERATE_INFOPLIST_FILE'] = 'YES'
    config.build_settings['CODE_SIGN_STYLE'] = 'Automatic'
    config.build_settings['CLANG_ENABLE_MODULES'] = 'YES'
    config.build_settings['LD_RUNPATH_SEARCH_PATHS'] = '$(inherited) @executable_path/../Frameworks @loader_path/../Frameworks'
    config.build_settings['DEFINES_MODULE'] = 'YES' if is_framework
  end
end

def add_swift_files(project:, target:, glob:)
  Dir.glob(glob).sort.each do |path|
    file_ref = project.main_group.find_file_by_path(path) || project.main_group.new_file(path)
    target.source_build_phase.add_file_reference(file_ref, true)
  end
end

def add_resource_files(project:, target:, glob:)
  Dir.glob(glob).sort.each do |path|
    file_ref = project.main_group.find_file_by_path(path) || project.main_group.new_file(path)
    target.resources_build_phase.add_file_reference(file_ref, true)
  end
end

add_swift_files(project: project, target: core_target, glob: File.join(ROOT, 'Sources/NESTextCore/**/*.swift'))
add_swift_files(project: project, target: definitions_target, glob: File.join(ROOT, 'Sources/NESTextDefinitions/**/*.swift'))
add_swift_files(project: project, target: app_target, glob: File.join(ROOT, 'Sources/NESTextApp/**/*.swift'))
add_swift_files(project: project, target: tests_target, glob: File.join(ROOT, 'Tests/NESTextCoreTests/**/*.swift'))

add_resource_files(project: project, target: definitions_target, glob: File.join(ROOT, 'Sources/NESTextDefinitions/Resources/**/*.json'))
add_resource_files(project: project, target: tests_target, glob: File.join(ROOT, 'Tests/NESTextCoreTests/Fixtures/**/*'))

definitions_target.add_dependency(core_target)
app_target.add_dependency(core_target)
app_target.add_dependency(definitions_target)
tests_target.add_dependency(core_target)

[core_target.product_reference].each do |product_ref|
  definitions_target.frameworks_build_phase.add_file_reference(product_ref, true)
  app_target.frameworks_build_phase.add_file_reference(product_ref, true)
  tests_target.frameworks_build_phase.add_file_reference(product_ref, true)
end

[definitions_target.product_reference].each do |product_ref|
  app_target.frameworks_build_phase.add_file_reference(product_ref, true)
end

embed_phase = app_target.copy_files_build_phases.find { |phase| phase.name == 'Embed Frameworks' } || app_target.new_copy_files_build_phase('Embed Frameworks')
embed_phase.symbol_dst_subfolder_spec = :frameworks

[core_target.product_reference, definitions_target.product_reference].each do |product_ref|
  build_file = embed_phase.add_file_reference(product_ref, true)
  build_file.settings = { 'ATTRIBUTES' => ['CodeSignOnCopy', 'RemoveHeadersOnCopy'] }
end

project.save

app_scheme = Xcodeproj::XCScheme.new
app_scheme.add_build_target(app_target)
app_scheme.set_launch_target(app_target)
app_scheme.add_test_target(tests_target)
app_scheme.save_as(PROJECT_PATH, 'NESTextApp', true)

test_scheme = Xcodeproj::XCScheme.new
test_scheme.add_build_target(core_target)
test_scheme.add_test_target(tests_target)
test_scheme.save_as(PROJECT_PATH, 'NESTextCoreTests', true)

puts "Generated #{PROJECT_PATH}"
