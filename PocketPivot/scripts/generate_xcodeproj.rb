#!/usr/bin/env ruby

require "xcodeproj"

project_root = File.expand_path("..", __dir__)
project_path = File.join(project_root, "PocketPivot.xcodeproj")
app_entries = %w[
  App
  Assets.xcassets
  Features
  Models
  Support
  PocketPivotApp.swift
  Info.plist
  PrivacyInfo.xcprivacy
  GoogleService-Info.plist
].select { |entry| File.exist?(File.join(project_root, entry)) }
swift_packages = [
  {
    repository_url: "https://github.com/firebase/firebase-ios-sdk.git",
    minimum_version: "12.7.0",
    products: ["FirebaseCore", "FirebaseAnalytics"],
  },
  {
    repository_url: "https://github.com/googleads/swift-package-manager-google-mobile-ads.git",
    minimum_version: "12.0.0",
    products: ["GoogleMobileAds"],
  },
]

project = Xcodeproj::Project.new(project_path)
project.root_object.attributes["LastSwiftMigration"] = "2600"

app_target = project.new_target(:application, "PocketPivot", :ios, "17.0")
tests_target = project.new_target(:unit_test_bundle, "PocketPivotTests", :ios, "17.0")
tests_target.add_dependency(app_target)

sources_group = project.main_group.new_group("PocketPivot")
tests_group = project.main_group.new_group("PocketPivotTests", "PocketPivotTests")
scripts_group = project.main_group.new_group("scripts", "scripts")

def add_grouped_files(parent_group, disk_path)
  refs = []

  Dir.children(disk_path).sort.each do |entry|
    next if entry.start_with?(".")

    absolute_path = File.join(disk_path, entry)
    if File.directory?(absolute_path) && File.extname(entry) != ".xcassets"
      group = parent_group.new_group(entry, entry)
      refs.concat(add_grouped_files(group, absolute_path))
    else
      refs << parent_group.new_file(entry)
    end
  end

  refs
end

app_refs = app_entries.flat_map do |entry|
  absolute_path = File.join(project_root, entry)
  if File.directory?(absolute_path) && File.extname(entry) != ".xcassets"
    group = sources_group.new_group(File.basename(entry), entry)
    add_grouped_files(group, absolute_path)
  else
    [sources_group.new_file(entry)]
  end
end
test_refs = add_grouped_files(tests_group, File.join(project_root, "PocketPivotTests"))
scripts_group.new_file("generate_xcodeproj.rb")

app_refs.each do |ref|
  path = ref.path
  case File.extname(path)
  when ".swift"
    app_target.source_build_phase.add_file_reference(ref)
  when ".xcassets", ".md", ".plist", ".xcprivacy"
    next if File.basename(path) == "Info.plist"
    app_target.resources_build_phase.add_file_reference(ref)
  end
end

test_refs.each do |ref|
  next unless File.extname(ref.path) == ".swift"

  tests_target.source_build_phase.add_file_reference(ref)
end

swift_packages.each do |package_definition|
  package_reference = project.new(Xcodeproj::Project::Object::XCRemoteSwiftPackageReference)
  package_reference.repositoryURL = package_definition[:repository_url]
  package_reference.requirement = {
    "kind" => "upToNextMajorVersion",
    "minimumVersion" => package_definition[:minimum_version],
  }
  project.root_object.package_references << package_reference

  package_definition[:products].each do |product_name|
    package_product = project.new(Xcodeproj::Project::Object::XCSwiftPackageProductDependency)
    package_product.package = package_reference
    package_product.product_name = product_name
    app_target.package_product_dependencies << package_product

    build_file = project.new(Xcodeproj::Project::Object::PBXBuildFile)
    build_file.product_ref = package_product
    app_target.frameworks_build_phase.files << build_file
  end
end

project.products_group ||= project.main_group.new_group("Products")
app_target.build_configurations.each do |config|
  config.build_settings["PRODUCT_BUNDLE_IDENTIFIER"] = "com.nodeskio.pocketpivot"
  config.build_settings["PRODUCT_NAME"] = "$(TARGET_NAME)"
  config.build_settings["GENERATE_INFOPLIST_FILE"] = "NO"
  config.build_settings["INFOPLIST_FILE"] = "Info.plist"
  config.build_settings["SWIFT_VERSION"] = "5.0"
  config.build_settings["TARGETED_DEVICE_FAMILY"] = "1,2"
  config.build_settings["IPHONEOS_DEPLOYMENT_TARGET"] = "17.0"
  config.build_settings["MARKETING_VERSION"] = "1.0"
  config.build_settings["CURRENT_PROJECT_VERSION"] = "1"
  config.build_settings["GAD_APPLICATION_IDENTIFIER"] = "ca-app-pub-2758577048307415~8790974401"
  config.build_settings["POCKETPIVOT_FIREBASE_ANALYTICS_ENABLED"] = "NO"
  config.build_settings["POCKETPIVOT_REWARDED_REROLL_AD_UNIT_ID"] = "ca-app-pub-2758577048307415/7958894024"
  config.build_settings["POCKETPIVOT_REWARDED_REVIVE_AD_UNIT_ID"] = "ca-app-pub-2758577048307415/9334111917"
  config.build_settings["CODE_SIGN_STYLE"] = "Automatic"
  config.build_settings["LD_RUNPATH_SEARCH_PATHS"] = ["$(inherited)", "@executable_path/Frameworks"]
end

tests_target.build_configurations.each do |config|
  config.build_settings["PRODUCT_BUNDLE_IDENTIFIER"] = "com.nodeskio.pocketpivot.tests"
  config.build_settings["PRODUCT_NAME"] = "$(TARGET_NAME)"
  config.build_settings["GENERATE_INFOPLIST_FILE"] = "YES"
  config.build_settings["SWIFT_VERSION"] = "5.0"
  config.build_settings["IPHONEOS_DEPLOYMENT_TARGET"] = "17.0"
  config.build_settings["TARGETED_DEVICE_FAMILY"] = "1,2"
  config.build_settings["LD_RUNPATH_SEARCH_PATHS"] = ["$(inherited)", "@executable_path/Frameworks", "@loader_path/Frameworks"]
  config.build_settings["TEST_TARGET_NAME"] = "PocketPivot"
  config.build_settings["BUNDLE_LOADER"] = "$(TEST_HOST)"
  config.build_settings["TEST_HOST"] = "$(BUILT_PRODUCTS_DIR)/PocketPivot.app/PocketPivot"
end

project.save
