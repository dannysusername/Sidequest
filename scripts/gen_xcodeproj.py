"""Writes QuestPin.xcodeproj (project.pbxproj + a shared scheme) from the files on disk.

Run from the repo root:  python3 scripts/gen_xcodeproj.py
IDs are derived from file paths, so re-running gives the same project.
"""
import hashlib
import os
import sys

ROOT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), ".."))
APP = "QuestPin"
TESTS = "QuestPinTests"
BUNDLE_ID = "com.dannysusername.questpin"
IOS = "17.0"


def oid(*parts):
    return hashlib.md5("|".join(parts).encode()).hexdigest()[:24].upper()


def q(s):
    safe = all(c.isalnum() or c in "._/$" for c in s)
    return s if safe and s else '"' + s.replace('"', '\\"') + '"'


def walk(folder):
    """Return (dirs, files) of a folder relative to ROOT, sorted, skipping hidden files."""
    full = os.path.join(ROOT, folder)
    entries = sorted(e for e in os.listdir(full) if not e.startswith("."))
    dirs = [e for e in entries if os.path.isdir(os.path.join(full, e)) and not e.endswith(".xcassets")]
    files = [e for e in entries if e not in dirs]
    return dirs, files


file_refs = {}     # path -> (id, name, filetype)
groups = {}        # path -> (id, name, children ids)
app_sources, app_resources, test_sources = [], [], []


def filetype(name):
    if name.endswith(".swift"):
        return "sourcecode.swift"
    if name.endswith(".xcassets"):
        return "folder.assetcatalog"
    if name.endswith(".plist"):
        return "text.plist.xml"
    return "text"


def build_group(folder, target):
    dirs, files = walk(folder)
    children = []
    for d in dirs:
        children.append(build_group(os.path.join(folder, d), target))
    for f in files:
        path = os.path.join(folder, f)
        fid = oid("file", path)
        file_refs[path] = (fid, f, filetype(f))
        children.append(fid)
        if f.endswith(".swift"):
            (app_sources if target == APP else test_sources).append(path)
        elif f.endswith(".xcassets"):
            app_resources.append(path)
    gid = oid("group", folder)
    groups[folder] = (gid, os.path.basename(folder), children)
    return gid


app_group = build_group(APP, APP)
test_group = build_group(TESTS, TESTS)

ids = {k: oid(k) for k in [
    "project", "main_group", "products_group", "app_product", "test_product",
    "app_target", "test_target", "app_sources_phase", "app_resources_phase", "app_frameworks_phase",
    "test_sources_phase", "test_resources_phase", "test_frameworks_phase",
    "proxy", "dependency",
    "proj_configs", "proj_debug", "proj_release",
    "app_configs", "app_debug", "app_release",
    "test_configs", "test_debug", "test_release",
]}
build_files = {p: oid("build", p) for p in app_sources + app_resources + test_sources}

L = []
w = L.append
w("// !$*UTF8*$!")
w("{")
w("\tarchiveVersion = 1;")
w("\tclasses = {")
w("\t};")
w("\tobjectVersion = 56;")
w("\tobjects = {")

w("\n/* Begin PBXBuildFile section */")
for p in app_sources + test_sources:
    name = file_refs[p][1]
    phase = "Sources"
    w(f"\t\t{build_files[p]} /* {name} in {phase} */ = {{isa = PBXBuildFile; fileRef = {file_refs[p][0]} /* {name} */; }};")
for p in app_resources:
    name = file_refs[p][1]
    w(f"\t\t{build_files[p]} /* {name} in Resources */ = {{isa = PBXBuildFile; fileRef = {file_refs[p][0]} /* {name} */; }};")
w("/* End PBXBuildFile section */")

w("\n/* Begin PBXContainerItemProxy section */")
w(f"\t\t{ids['proxy']} /* PBXContainerItemProxy */ = {{")
w("\t\t\tisa = PBXContainerItemProxy;")
w(f"\t\t\tcontainerPortal = {ids['project']} /* Project object */;")
w("\t\t\tproxyType = 1;")
w(f"\t\t\tremoteGlobalIDString = {ids['app_target']};")
w(f"\t\t\tremoteInfo = {APP};")
w("\t\t};")
w("/* End PBXContainerItemProxy section */")

w("\n/* Begin PBXFileReference section */")
w(f"\t\t{ids['app_product']} /* {APP}.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = {APP}.app; sourceTree = BUILT_PRODUCTS_DIR; }};")
w(f"\t\t{ids['test_product']} /* {TESTS}.xctest */ = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = {TESTS}.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};")
for path, (fid, name, ftype) in sorted(file_refs.items(), key=lambda kv: kv[1][0]):
    key = "lastKnownFileType"
    w(f"\t\t{fid} /* {name} */ = {{isa = PBXFileReference; {key} = {ftype}; path = {q(name)}; sourceTree = \"<group>\"; }};")
w("/* End PBXFileReference section */")

w("\n/* Begin PBXFrameworksBuildPhase section */")
for key in ["app_frameworks_phase", "test_frameworks_phase"]:
    w(f"\t\t{ids[key]} /* Frameworks */ = {{")
    w("\t\t\tisa = PBXFrameworksBuildPhase;")
    w("\t\t\tbuildActionMask = 2147483647;")
    w("\t\t\tfiles = (")
    w("\t\t\t);")
    w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t\t};")
w("/* End PBXFrameworksBuildPhase section */")

w("\n/* Begin PBXGroup section */")
w(f"\t\t{ids['main_group']} = {{")
w("\t\t\tisa = PBXGroup;")
w("\t\t\tchildren = (")
w(f"\t\t\t\t{app_group} /* {APP} */,")
w(f"\t\t\t\t{test_group} /* {TESTS} */,")
w(f"\t\t\t\t{ids['products_group']} /* Products */,")
w("\t\t\t);")
w("\t\t\tsourceTree = \"<group>\";")
w("\t\t};")
w(f"\t\t{ids['products_group']} /* Products */ = {{")
w("\t\t\tisa = PBXGroup;")
w("\t\t\tchildren = (")
w(f"\t\t\t\t{ids['app_product']} /* {APP}.app */,")
w(f"\t\t\t\t{ids['test_product']} /* {TESTS}.xctest */,")
w("\t\t\t);")
w("\t\t\tname = Products;")
w("\t\t\tsourceTree = \"<group>\";")
w("\t\t};")
names_by_id = {v[0]: v[1] for v in file_refs.values()}
names_by_id.update({v[0]: v[1] for v in groups.values()})
for folder, (gid, name, children) in sorted(groups.items(), key=lambda kv: kv[1][0]):
    w(f"\t\t{gid} /* {name} */ = {{")
    w("\t\t\tisa = PBXGroup;")
    w("\t\t\tchildren = (")
    for c in children:
        w(f"\t\t\t\t{c} /* {names_by_id[c]} */,")
    w("\t\t\t);")
    w(f"\t\t\tpath = {q(name)};")
    w("\t\t\tsourceTree = \"<group>\";")
    w("\t\t};")
w("/* End PBXGroup section */")

w("\n/* Begin PBXNativeTarget section */")
w(f"\t\t{ids['app_target']} /* {APP} */ = {{")
w("\t\t\tisa = PBXNativeTarget;")
w(f"\t\t\tbuildConfigurationList = {ids['app_configs']} /* Build configuration list for PBXNativeTarget \"{APP}\" */;")
w("\t\t\tbuildPhases = (")
w(f"\t\t\t\t{ids['app_sources_phase']} /* Sources */,")
w(f"\t\t\t\t{ids['app_frameworks_phase']} /* Frameworks */,")
w(f"\t\t\t\t{ids['app_resources_phase']} /* Resources */,")
w("\t\t\t);")
w("\t\t\tbuildRules = (")
w("\t\t\t);")
w("\t\t\tdependencies = (")
w("\t\t\t);")
w(f"\t\t\tname = {APP};")
w(f"\t\t\tproductName = {APP};")
w(f"\t\t\tproductReference = {ids['app_product']} /* {APP}.app */;")
w("\t\t\tproductType = \"com.apple.product-type.application\";")
w("\t\t};")
w(f"\t\t{ids['test_target']} /* {TESTS} */ = {{")
w("\t\t\tisa = PBXNativeTarget;")
w(f"\t\t\tbuildConfigurationList = {ids['test_configs']} /* Build configuration list for PBXNativeTarget \"{TESTS}\" */;")
w("\t\t\tbuildPhases = (")
w(f"\t\t\t\t{ids['test_sources_phase']} /* Sources */,")
w(f"\t\t\t\t{ids['test_frameworks_phase']} /* Frameworks */,")
w(f"\t\t\t\t{ids['test_resources_phase']} /* Resources */,")
w("\t\t\t);")
w("\t\t\tbuildRules = (")
w("\t\t\t);")
w("\t\t\tdependencies = (")
w(f"\t\t\t\t{ids['dependency']} /* PBXTargetDependency */,")
w("\t\t\t);")
w(f"\t\t\tname = {TESTS};")
w(f"\t\t\tproductName = {TESTS};")
w(f"\t\t\tproductReference = {ids['test_product']} /* {TESTS}.xctest */;")
w("\t\t\tproductType = \"com.apple.product-type.bundle.unit-test\";")
w("\t\t};")
w("/* End PBXNativeTarget section */")

w("\n/* Begin PBXProject section */")
w(f"\t\t{ids['project']} /* Project object */ = {{")
w("\t\t\tisa = PBXProject;")
w("\t\t\tattributes = {")
w("\t\t\t\tBuildIndependentTargetsInParallel = 1;")
w("\t\t\t\tLastSwiftUpdateCheck = 1500;")
w("\t\t\t\tLastUpgradeCheck = 1500;")
w("\t\t\t\tTargetAttributes = {")
w(f"\t\t\t\t\t{ids['app_target']} = {{")
w("\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;")
w("\t\t\t\t\t};")
w(f"\t\t\t\t\t{ids['test_target']} = {{")
w("\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;")
w(f"\t\t\t\t\t\tTestTargetID = {ids['app_target']};")
w("\t\t\t\t\t};")
w("\t\t\t\t};")
w("\t\t\t};")
w(f"\t\t\tbuildConfigurationList = {ids['proj_configs']} /* Build configuration list for PBXProject \"{APP}\" */;")
w("\t\t\tcompatibilityVersion = \"Xcode 14.0\";")
w("\t\t\tdevelopmentRegion = en;")
w("\t\t\thasScannedForEncodings = 0;")
w("\t\t\tknownRegions = (")
w("\t\t\t\ten,")
w("\t\t\t\tBase,")
w("\t\t\t);")
w(f"\t\t\tmainGroup = {ids['main_group']};")
w(f"\t\t\tproductRefGroup = {ids['products_group']} /* Products */;")
w("\t\t\tprojectDirPath = \"\";")
w("\t\t\tprojectRoot = \"\";")
w("\t\t\ttargets = (")
w(f"\t\t\t\t{ids['app_target']} /* {APP} */,")
w(f"\t\t\t\t{ids['test_target']} /* {TESTS} */,")
w("\t\t\t);")
w("\t\t};")
w("/* End PBXProject section */")

w("\n/* Begin PBXResourcesBuildPhase section */")
w(f"\t\t{ids['app_resources_phase']} /* Resources */ = {{")
w("\t\t\tisa = PBXResourcesBuildPhase;")
w("\t\t\tbuildActionMask = 2147483647;")
w("\t\t\tfiles = (")
for p in app_resources:
    w(f"\t\t\t\t{build_files[p]} /* {file_refs[p][1]} in Resources */,")
w("\t\t\t);")
w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
w("\t\t};")
w(f"\t\t{ids['test_resources_phase']} /* Resources */ = {{")
w("\t\t\tisa = PBXResourcesBuildPhase;")
w("\t\t\tbuildActionMask = 2147483647;")
w("\t\t\tfiles = (")
w("\t\t\t);")
w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
w("\t\t};")
w("/* End PBXResourcesBuildPhase section */")

w("\n/* Begin PBXSourcesBuildPhase section */")
for key, srcs in [("app_sources_phase", app_sources), ("test_sources_phase", test_sources)]:
    w(f"\t\t{ids[key]} /* Sources */ = {{")
    w("\t\t\tisa = PBXSourcesBuildPhase;")
    w("\t\t\tbuildActionMask = 2147483647;")
    w("\t\t\tfiles = (")
    for p in srcs:
        w(f"\t\t\t\t{build_files[p]} /* {file_refs[p][1]} in Sources */,")
    w("\t\t\t);")
    w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t\t};")
w("/* End PBXSourcesBuildPhase section */")

w("\n/* Begin PBXTargetDependency section */")
w(f"\t\t{ids['dependency']} /* PBXTargetDependency */ = {{")
w("\t\t\tisa = PBXTargetDependency;")
w(f"\t\t\ttarget = {ids['app_target']} /* {APP} */;")
w(f"\t\t\ttargetProxy = {ids['proxy']} /* PBXContainerItemProxy */;")
w("\t\t};")
w("/* End PBXTargetDependency section */")


def config(cid, name, settings):
    w(f"\t\t{cid} /* {name} */ = {{")
    w("\t\t\tisa = XCBuildConfiguration;")
    w("\t\t\tbuildSettings = {")
    for k in sorted(settings):
        v = settings[k]
        if isinstance(v, list):
            w(f"\t\t\t\t{k} = (")
            for item in v:
                w(f"\t\t\t\t\t{q(item)},")
            w("\t\t\t\t);")
        else:
            w(f"\t\t\t\t{k} = {q(str(v))};")
    w("\t\t\t};")
    w(f"\t\t\tname = {name};")
    w("\t\t};")


common = {
    "ALWAYS_SEARCH_USER_PATHS": "NO",
    "ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS": "YES",
    "CLANG_ANALYZER_NONNULL": "YES",
    "CLANG_CXX_LANGUAGE_STANDARD": "gnu++20",
    "CLANG_ENABLE_MODULES": "YES",
    "CLANG_ENABLE_OBJC_ARC": "YES",
    "CLANG_ENABLE_OBJC_WEAK": "YES",
    "COPY_PHASE_STRIP": "NO",
    "ENABLE_STRICT_OBJC_MSGSEND": "YES",
    "ENABLE_USER_SCRIPT_SANDBOXING": "YES",
    "GCC_C_LANGUAGE_STANDARD": "gnu17",
    "GCC_NO_COMMON_BLOCKS": "YES",
    "GCC_WARN_64_TO_32_BIT_CONVERSION": "YES",
    "GCC_WARN_ABOUT_RETURN_TYPE": "YES_ERROR",
    "GCC_WARN_UNDECLARED_SELECTOR": "YES",
    "GCC_WARN_UNINITIALIZED_AUTOS": "YES_AGGRESSIVE",
    "GCC_WARN_UNUSED_FUNCTION": "YES",
    "GCC_WARN_UNUSED_VARIABLE": "YES",
    "IPHONEOS_DEPLOYMENT_TARGET": IOS,
    "LOCALIZATION_PREFERS_STRING_CATALOGS": "YES",
    "MTL_FAST_MATH": "YES",
    "SDKROOT": "iphoneos",
}
proj_debug = dict(common, **{
    "DEBUG_INFORMATION_FORMAT": "dwarf",
    "ENABLE_TESTABILITY": "YES",
    "GCC_DYNAMIC_NO_PIC": "NO",
    "GCC_OPTIMIZATION_LEVEL": "0",
    "GCC_PREPROCESSOR_DEFINITIONS": ["DEBUG=1", "$(inherited)"],
    "MTL_ENABLE_DEBUG_INFO": "INCLUDE_SOURCE",
    "ONLY_ACTIVE_ARCH": "YES",
    "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG $(inherited)",
    "SWIFT_OPTIMIZATION_LEVEL": "-Onone",
})
proj_release = dict(common, **{
    "DEBUG_INFORMATION_FORMAT": "dwarf-with-dsym",
    "ENABLE_NS_ASSERTIONS": "NO",
    "MTL_ENABLE_DEBUG_INFO": "NO",
    "SWIFT_COMPILATION_MODE": "wholemodule",
    "VALIDATE_PRODUCT": "YES",
})
app = {
    "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
    "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "AccentColor",
    "CODE_SIGN_STYLE": "Automatic",
    "CURRENT_PROJECT_VERSION": "1",
    "DEVELOPMENT_TEAM": "",
    "ENABLE_PREVIEWS": "YES",
    "GENERATE_INFOPLIST_FILE": "NO",
    "INFOPLIST_FILE": f"{APP}/Resources/Info.plist",
    "LD_RUNPATH_SEARCH_PATHS": ["$(inherited)", "@executable_path/Frameworks"],
    "MARKETING_VERSION": "1.0",
    "PRODUCT_BUNDLE_IDENTIFIER": BUNDLE_ID,
    "PRODUCT_NAME": "$(TARGET_NAME)",
    "SUPPORTED_PLATFORMS": "iphoneos iphonesimulator",
    "SUPPORTS_MACCATALYST": "NO",
    "SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD": "NO",
    "SWIFT_EMIT_LOC_STRINGS": "YES",
    "SWIFT_VERSION": "5.0",
    "TARGETED_DEVICE_FAMILY": "1",
}
tests = {
    "BUNDLE_LOADER": "$(TEST_HOST)",
    "CODE_SIGN_STYLE": "Automatic",
    "CURRENT_PROJECT_VERSION": "1",
    "DEVELOPMENT_TEAM": "",
    "GENERATE_INFOPLIST_FILE": "YES",
    "MARKETING_VERSION": "1.0",
    "PRODUCT_BUNDLE_IDENTIFIER": BUNDLE_ID + ".tests",
    "PRODUCT_NAME": "$(TARGET_NAME)",
    "SWIFT_EMIT_LOC_STRINGS": "NO",
    "SWIFT_VERSION": "5.0",
    "TARGETED_DEVICE_FAMILY": "1",
    "TEST_HOST": f"$(BUILT_PRODUCTS_DIR)/{APP}.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/{APP}",
}

w("\n/* Begin XCBuildConfiguration section */")
config(ids["proj_debug"], "Debug", proj_debug)
config(ids["proj_release"], "Release", proj_release)
config(ids["app_debug"], "Debug", app)
config(ids["app_release"], "Release", app)
config(ids["test_debug"], "Debug", tests)
config(ids["test_release"], "Release", tests)
w("/* End XCBuildConfiguration section */")

w("\n/* Begin XCConfigurationList section */")
for key, label, dbg, rel in [
    ("proj_configs", f"PBXProject \"{APP}\"", "proj_debug", "proj_release"),
    ("app_configs", f"PBXNativeTarget \"{APP}\"", "app_debug", "app_release"),
    ("test_configs", f"PBXNativeTarget \"{TESTS}\"", "test_debug", "test_release"),
]:
    w(f"\t\t{ids[key]} /* Build configuration list for {label} */ = {{")
    w("\t\t\tisa = XCConfigurationList;")
    w("\t\t\tbuildConfigurations = (")
    w(f"\t\t\t\t{ids[dbg]} /* Debug */,")
    w(f"\t\t\t\t{ids[rel]} /* Release */,")
    w("\t\t\t);")
    w("\t\t\tdefaultConfigurationIsVisible = 0;")
    w("\t\t\tdefaultConfigurationName = Release;")
    w("\t\t};")
w("/* End XCConfigurationList section */")
w("\t};")
w(f"\trootObject = {ids['project']} /* Project object */;")
w("}")

proj_dir = os.path.join(ROOT, f"{APP}.xcodeproj")
os.makedirs(os.path.join(proj_dir, "xcshareddata", "xcschemes"), exist_ok=True)
with open(os.path.join(proj_dir, "project.pbxproj"), "w") as fh:
    fh.write("\n".join(L) + "\n")

ws = os.path.join(proj_dir, "project.xcworkspace")
os.makedirs(ws, exist_ok=True)
with open(os.path.join(ws, "contents.xcworkspacedata"), "w") as fh:
    fh.write('<?xml version="1.0" encoding="UTF-8"?>\n<Workspace\n   version = "1.0">\n   <FileRef\n      location = "self:">\n   </FileRef>\n</Workspace>\n')


def ref(target_id, product, name):
    return (f'            <BuildableReference\n               BuildableIdentifier = "primary"\n'
            f'               BlueprintIdentifier = "{target_id}"\n               BuildableName = "{product}"\n'
            f'               BlueprintName = "{name}"\n               ReferencedContainer = "container:{APP}.xcodeproj">\n'
            f'            </BuildableReference>\n')


app_ref = ref(ids["app_target"], f"{APP}.app", APP)
test_ref = ref(ids["test_target"], f"{TESTS}.xctest", TESTS)
scheme = f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "1500"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
{app_ref}         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      shouldUseLaunchSchemeArgsEnv = "YES">
      <Testables>
         <TestableReference
            skipped = "NO">
{test_ref}         </TestableReference>
      </Testables>
   </TestAction>
   <LaunchAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
{app_ref}      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction
      buildConfiguration = "Release"
      shouldUseLaunchSchemeArgsEnv = "YES"
      savedToolIdentifier = ""
      useCustomWorkingDirectory = "NO"
      debugDocumentVersioning = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
{app_ref}      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction
      buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
'''
with open(os.path.join(proj_dir, "xcshareddata", "xcschemes", f"{APP}.xcscheme"), "w") as fh:
    fh.write(scheme)

print(f"wrote {proj_dir}: {len(app_sources)} app sources, {len(test_sources)} test sources, {len(app_resources)} resources")
