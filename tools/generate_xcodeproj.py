#!/usr/bin/env python3
"""Regenerates BorrowedTime.xcodeproj from the files on disk.

The project was authored without a Mac, so the .pbxproj is generated rather than saved by Xcode.
Re-run after adding or removing Swift files:  python3 tools/generate_xcodeproj.py
Once you open and save the project in Xcode you can stop using this script and let Xcode own the file.
"""
import hashlib
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
APP = "BorrowedTime"
TESTS = "BorrowedTimeTests"
BUNDLE_ID = "com.changeme.borrowedtime"
DEPLOYMENT = "17.0"


def oid(*parts):
    return hashlib.md5("/".join(parts).encode()).hexdigest()[:24].upper()


def q(s):
    safe = all(c.isalnum() or c in "._/$" for c in s) and s
    return s if safe else '"' + s.replace('"', '\\"') + '"'


def collect(folder, exts):
    out = []
    base = os.path.join(ROOT, folder)
    for dirpath, dirnames, filenames in os.walk(base):
        dirnames[:] = sorted(d for d in dirnames if not d.endswith(".xcassets"))
        rel = os.path.relpath(dirpath, ROOT).replace(os.sep, "/")
        for f in sorted(filenames):
            if os.path.splitext(f)[1] in exts:
                out.append(f"{rel}/{f}")
    return out


app_sources = collect(APP, {".swift"})
test_sources = collect(TESTS, {".swift"})
assets = f"{APP}/Assets.xcassets"
infoplist = f"{APP}/Info.plist"

objects = {}  # id -> text
groups = {}   # path -> list of child ids


def add_file(path, filetype):
    fid = oid("file", path)
    name = os.path.basename(path)
    objects[fid] = (f"{fid} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = {filetype}; "
                    f"path = {q(name)}; sourceTree = \"<group>\"; }};")
    parent = os.path.dirname(path)
    groups.setdefault(parent, []).append(fid)
    # make sure parent chain exists
    while parent and "/" in parent:
        gp = os.path.dirname(parent)
        groups.setdefault(gp, [])
        gid = oid("group", parent)
        if gid not in groups[gp]:
            groups[gp].append(gid)
        parent = gp
    return fid


build_files = {}


def add_build(fid, path, phase):
    bid = oid("build", phase, path)
    build_files[bid] = (f"{bid} /* {os.path.basename(path)} in {phase} */ = {{isa = PBXBuildFile; fileRef = {fid} /* {os.path.basename(path)} */; }};")
    return bid


app_src_builds = [add_build(add_file(p, "sourcecode.swift"), p, "Sources") for p in app_sources]
test_src_builds = [add_build(add_file(p, "sourcecode.swift"), p, "Sources") for p in test_sources]
assets_fid = add_file(assets, "folder.assetcatalog")
assets_build = add_build(assets_fid, assets, "Resources")
add_file(infoplist, "text.plist.xml")
readme_fid = oid("file", "README.md")
objects[readme_fid] = f'{readme_fid} /* README.md */ = {{isa = PBXFileReference; lastKnownFileType = net.daringfireball.markdown; path = README.md; sourceTree = "<group>"; }};'

APP_PRODUCT = oid("product", "app")
TEST_PRODUCT = oid("product", "tests")
objects[APP_PRODUCT] = f'{APP_PRODUCT} /* {APP}.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = {APP}.app; sourceTree = BUILT_PRODUCTS_DIR; }};'
objects[TEST_PRODUCT] = f'{TEST_PRODUCT} /* {TESTS}.xctest */ = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = {TESTS}.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};'

MAIN_GROUP = oid("group", "<main>")
PRODUCTS_GROUP = oid("group", "<products>")


def sort_children(path, ids):
    # groups first, then files, alphabetical
    def key(i):
        is_group = any(i == oid("group", p) for p in groups)
        name = objects.get(i, "")
        return (0 if is_group else 1, name.split("/*")[1] if "/*" in name else i)
    return ids


group_objs = []
for path in sorted(groups):
    if path == "":
        continue
    gid = oid("group", path)
    kids = groups[path]
    kids_sorted = sorted([k for k in kids if k not in objects], key=lambda k: k) + \
        sorted([k for k in kids if k in objects], key=lambda k: objects[k].split("/* ")[1])
    # resolve group names for sub-groups
    def label(k):
        for p in groups:
            if oid("group", p) == k:
                return os.path.basename(p)
        return objects[k].split("/* ")[1].split(" */")[0]
    kids_sorted = sorted(kids, key=lambda k: (k in objects, label(k).lower()))
    children = "\n".join(f"\t\t\t\t{k} /* {label(k)} */," for k in kids_sorted)
    group_objs.append(f"{gid} /* {os.path.basename(path)} */ = {{\n\t\t\tisa = PBXGroup;\n\t\t\tchildren = (\n{children}\n\t\t\t);\n\t\t\tpath = {q(os.path.basename(path))};\n\t\t\tsourceTree = \"<group>\";\n\t\t}};")

top_groups = [oid("group", APP), oid("group", TESTS)]
group_objs.append(f"{MAIN_GROUP} = {{\n\t\t\tisa = PBXGroup;\n\t\t\tchildren = (\n\t\t\t\t{readme_fid} /* README.md */,\n\t\t\t\t{top_groups[0]} /* {APP} */,\n\t\t\t\t{top_groups[1]} /* {TESTS} */,\n\t\t\t\t{PRODUCTS_GROUP} /* Products */,\n\t\t\t);\n\t\t\tsourceTree = \"<group>\";\n\t\t}};")
group_objs.append(f"{PRODUCTS_GROUP} /* Products */ = {{\n\t\t\tisa = PBXGroup;\n\t\t\tchildren = (\n\t\t\t\t{APP_PRODUCT} /* {APP}.app */,\n\t\t\t\t{TEST_PRODUCT} /* {TESTS}.xctest */,\n\t\t\t);\n\t\t\tname = Products;\n\t\t\tsourceTree = \"<group>\";\n\t\t}};")

APP_TARGET = oid("target", "app")
TEST_TARGET = oid("target", "tests")
PROJECT = oid("project")
APP_SOURCES_PHASE = oid("phase", "app", "sources")
APP_RES_PHASE = oid("phase", "app", "resources")
APP_FW_PHASE = oid("phase", "app", "frameworks")
TEST_SOURCES_PHASE = oid("phase", "tests", "sources")
TEST_RES_PHASE = oid("phase", "tests", "resources")
TEST_FW_PHASE = oid("phase", "tests", "frameworks")
DEP = oid("dependency")
PROXY = oid("proxy")


def phase(pid, isa, name, files):
    lines = "\n".join(f"\t\t\t\t{b} /* {build_files[b].split('/* ')[1].split(' */')[0]} */," for b in files)
    return f"{pid} /* {name} */ = {{\n\t\t\tisa = {isa};\n\t\t\tbuildActionMask = 2147483647;\n\t\t\tfiles = (\n{lines}\n\t\t\t);\n\t\t\trunOnlyForDeploymentPostprocessing = 0;\n\t\t}};"


def settings(d):
    return "\n".join(f"\t\t\t\t{k} = {v};" for k, v in d.items())


COMMON_DEBUG = {
    "ALWAYS_SEARCH_USER_PATHS": "NO",
    "CLANG_ENABLE_MODULES": "YES",
    "CLANG_ENABLE_OBJC_ARC": "YES",
    "COPY_PHASE_STRIP": "NO",
    "DEBUG_INFORMATION_FORMAT": "dwarf",
    "ENABLE_STRICT_OBJC_MSGSEND": "YES",
    "ENABLE_TESTABILITY": "YES",
    "ENABLE_USER_SCRIPT_SANDBOXING": "YES",
    "GCC_DYNAMIC_NO_PIC": "NO",
    "GCC_OPTIMIZATION_LEVEL": "0",
    "GCC_PREPROCESSOR_DEFINITIONS": '("DEBUG=1", "$(inherited)")',
    "IPHONEOS_DEPLOYMENT_TARGET": DEPLOYMENT,
    "MTL_ENABLE_DEBUG_INFO": "INCLUDE_SOURCE",
    "ONLY_ACTIVE_ARCH": "YES",
    "SDKROOT": "iphoneos",
    "SWIFT_ACTIVE_COMPILATION_CONDITIONS": '"DEBUG $(inherited)"',
    "SWIFT_OPTIMIZATION_LEVEL": '"-Onone"',
}
COMMON_RELEASE = {
    "ALWAYS_SEARCH_USER_PATHS": "NO",
    "CLANG_ENABLE_MODULES": "YES",
    "CLANG_ENABLE_OBJC_ARC": "YES",
    "COPY_PHASE_STRIP": "NO",
    "DEBUG_INFORMATION_FORMAT": '"dwarf-with-dsym"',
    "ENABLE_NS_ASSERTIONS": "NO",
    "ENABLE_STRICT_OBJC_MSGSEND": "YES",
    "ENABLE_USER_SCRIPT_SANDBOXING": "YES",
    "IPHONEOS_DEPLOYMENT_TARGET": DEPLOYMENT,
    "MTL_ENABLE_DEBUG_INFO": "NO",
    "SDKROOT": "iphoneos",
    "SWIFT_COMPILATION_MODE": "wholemodule",
    "VALIDATE_PRODUCT": "YES",
}
APP_SETTINGS = {
    "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
    "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "AccentColor",
    "CODE_SIGN_STYLE": "Automatic",
    "CURRENT_PROJECT_VERSION": "1",
    "DEVELOPMENT_TEAM": '""',
    "ENABLE_PREVIEWS": "YES",
    "GENERATE_INFOPLIST_FILE": "YES",
    "INFOPLIST_FILE": infoplist,
    "INFOPLIST_KEY_CFBundleDisplayName": '"Borrowed Time"',
    "INFOPLIST_KEY_LSApplicationCategoryType": '"public.app-category.social-networking"',
    "INFOPLIST_KEY_UIApplicationSceneManifest_Generation": "YES",
    "INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents": "YES",
    "INFOPLIST_KEY_UILaunchScreen_Generation": "YES",
    "INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone": "UIInterfaceOrientationPortrait",
    "IPHONEOS_DEPLOYMENT_TARGET": DEPLOYMENT,
    "LD_RUNPATH_SEARCH_PATHS": '("$(inherited)", "@executable_path/Frameworks")',
    "MARKETING_VERSION": "0.1",
    "PRODUCT_BUNDLE_IDENTIFIER": BUNDLE_ID,
    "PRODUCT_NAME": '"$(TARGET_NAME)"',
    "SWIFT_EMIT_LOC_STRINGS": "YES",
    "SWIFT_STRICT_CONCURRENCY": "minimal",
    "SWIFT_VERSION": "5.0",
    "TARGETED_DEVICE_FAMILY": "1",
}
TEST_SETTINGS = {
    "BUNDLE_LOADER": '"$(TEST_HOST)"',
    "CODE_SIGN_STYLE": "Automatic",
    "CURRENT_PROJECT_VERSION": "1",
    "DEVELOPMENT_TEAM": '""',
    "GENERATE_INFOPLIST_FILE": "YES",
    "IPHONEOS_DEPLOYMENT_TARGET": DEPLOYMENT,
    "MARKETING_VERSION": "0.1",
    "PRODUCT_BUNDLE_IDENTIFIER": BUNDLE_ID + ".tests",
    "PRODUCT_NAME": '"$(TARGET_NAME)"',
    "SWIFT_EMIT_LOC_STRINGS": "NO",
    "SWIFT_STRICT_CONCURRENCY": "minimal",
    "SWIFT_VERSION": "5.0",
    "TARGETED_DEVICE_FAMILY": "1",
    "TEST_HOST": f'"$(BUILT_PRODUCTS_DIR)/{APP}.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/{APP}"',
}

configs = []
config_lists = []
for owner, label, debug, release in [
    ("project", f'PBXProject "{APP}"', COMMON_DEBUG, COMMON_RELEASE),
    ("app", f'PBXNativeTarget "{APP}"', APP_SETTINGS, APP_SETTINGS),
    ("tests", f'PBXNativeTarget "{TESTS}"', TEST_SETTINGS, TEST_SETTINGS),
]:
    d_id, r_id, l_id = oid("cfg", owner, "Debug"), oid("cfg", owner, "Release"), oid("cfglist", owner)
    configs.append(f"{d_id} /* Debug */ = {{\n\t\t\tisa = XCBuildConfiguration;\n\t\t\tbuildSettings = {{\n{settings(debug)}\n\t\t\t}};\n\t\t\tname = Debug;\n\t\t}};")
    configs.append(f"{r_id} /* Release */ = {{\n\t\t\tisa = XCBuildConfiguration;\n\t\t\tbuildSettings = {{\n{settings(release)}\n\t\t\t}};\n\t\t\tname = Release;\n\t\t}};")
    config_lists.append(f"{l_id} /* Build configuration list for {label} */ = {{\n\t\t\tisa = XCConfigurationList;\n\t\t\tbuildConfigurations = (\n\t\t\t\t{d_id} /* Debug */,\n\t\t\t\t{r_id} /* Release */,\n\t\t\t);\n\t\t\tdefaultConfigurationIsVisible = 0;\n\t\t\tdefaultConfigurationName = Release;\n\t\t}};")

targets = [
    f"""{APP_TARGET} /* {APP} */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {oid("cfglist", "app")} /* Build configuration list for PBXNativeTarget "{APP}" */;
\t\t\tbuildPhases = (
\t\t\t\t{APP_SOURCES_PHASE} /* Sources */,
\t\t\t\t{APP_FW_PHASE} /* Frameworks */,
\t\t\t\t{APP_RES_PHASE} /* Resources */,
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t);
\t\t\tname = {APP};
\t\t\tproductName = {APP};
\t\t\tproductReference = {APP_PRODUCT} /* {APP}.app */;
\t\t\tproductType = "com.apple.product-type.application";
\t\t}};""",
    f"""{TEST_TARGET} /* {TESTS} */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {oid("cfglist", "tests")} /* Build configuration list for PBXNativeTarget "{TESTS}" */;
\t\t\tbuildPhases = (
\t\t\t\t{TEST_SOURCES_PHASE} /* Sources */,
\t\t\t\t{TEST_FW_PHASE} /* Frameworks */,
\t\t\t\t{TEST_RES_PHASE} /* Resources */,
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t\t{DEP} /* PBXTargetDependency */,
\t\t\t);
\t\t\tname = {TESTS};
\t\t\tproductName = {TESTS};
\t\t\tproductReference = {TEST_PRODUCT} /* {TESTS}.xctest */;
\t\t\tproductType = "com.apple.product-type.bundle.unit-test";
\t\t}};""",
]

project = f"""{PROJECT} /* Project object */ = {{
\t\t\tisa = PBXProject;
\t\t\tattributes = {{
\t\t\t\tBuildIndependentTargetsInParallel = 1;
\t\t\t\tLastSwiftUpdateCheck = 1500;
\t\t\t\tLastUpgradeCheck = 1500;
\t\t\t\tTargetAttributes = {{
\t\t\t\t\t{APP_TARGET} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;
\t\t\t\t\t}};
\t\t\t\t\t{TEST_TARGET} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;
\t\t\t\t\t\tTestTargetID = {APP_TARGET};
\t\t\t\t\t}};
\t\t\t\t}};
\t\t\t}};
\t\t\tbuildConfigurationList = {oid("cfglist", "project")} /* Build configuration list for PBXProject "{APP}" */;
\t\t\tcompatibilityVersion = "Xcode 14.0";
\t\t\tdevelopmentRegion = en;
\t\t\thasScannedForEncodings = 0;
\t\t\tknownRegions = (
\t\t\t\ten,
\t\t\t\tBase,
\t\t\t);
\t\t\tmainGroup = {MAIN_GROUP};
\t\t\tproductRefGroup = {PRODUCTS_GROUP} /* Products */;
\t\t\tprojectDirPath = "";
\t\t\tprojectRoot = "";
\t\t\ttargets = (
\t\t\t\t{APP_TARGET} /* {APP} */,
\t\t\t\t{TEST_TARGET} /* {TESTS} */,
\t\t\t);
\t\t}};"""

proxy = f"""{PROXY} /* PBXContainerItemProxy */ = {{
\t\t\tisa = PBXContainerItemProxy;
\t\t\tcontainerPortal = {PROJECT} /* Project object */;
\t\t\tproxyType = 1;
\t\t\tremoteGlobalIDString = {APP_TARGET};
\t\t\tremoteInfo = {APP};
\t\t}};"""
dep = f"""{DEP} /* PBXTargetDependency */ = {{
\t\t\tisa = PBXTargetDependency;
\t\t\ttarget = {APP_TARGET} /* {APP} */;
\t\t\ttargetProxy = {PROXY} /* PBXContainerItemProxy */;
\t\t}};"""


def section(name, items):
    body = "\n".join("\t\t" + i for i in items)
    return f"\n/* Begin {name} section */\n{body}\n/* End {name} section */\n"


out = "// !$*UTF8*$!\n{\n\tarchiveVersion = 1;\n\tclasses = {\n\t};\n\tobjectVersion = 56;\n\tobjects = {\n"
out += section("PBXBuildFile", [build_files[k] for k in sorted(build_files)])
out += section("PBXContainerItemProxy", [proxy])
out += section("PBXFileReference", [objects[k] for k in sorted(objects)])
out += section("PBXFrameworksBuildPhase", [phase(APP_FW_PHASE, "PBXFrameworksBuildPhase", "Frameworks", []),
                                           phase(TEST_FW_PHASE, "PBXFrameworksBuildPhase", "Frameworks", [])])
out += section("PBXGroup", group_objs)
out += section("PBXNativeTarget", targets)
out += section("PBXProject", [project])
out += section("PBXResourcesBuildPhase", [phase(APP_RES_PHASE, "PBXResourcesBuildPhase", "Resources", [assets_build]),
                                          phase(TEST_RES_PHASE, "PBXResourcesBuildPhase", "Resources", [])])
out += section("PBXSourcesBuildPhase", [phase(APP_SOURCES_PHASE, "PBXSourcesBuildPhase", "Sources", app_src_builds),
                                        phase(TEST_SOURCES_PHASE, "PBXSourcesBuildPhase", "Sources", test_src_builds)])
out += section("PBXTargetDependency", [dep])
out += section("XCBuildConfiguration", configs)
out += section("XCConfigurationList", config_lists)
out += f"\t}};\n\trootObject = {PROJECT} /* Project object */;\n}}\n"

proj_dir = os.path.join(ROOT, f"{APP}.xcodeproj")
os.makedirs(os.path.join(proj_dir, "xcshareddata", "xcschemes"), exist_ok=True)
os.makedirs(os.path.join(proj_dir, "project.xcworkspace", "xcshareddata"), exist_ok=True)
with open(os.path.join(proj_dir, "project.pbxproj"), "w", newline="\n") as f:
    f.write(out)

with open(os.path.join(proj_dir, "project.xcworkspace", "contents.xcworkspacedata"), "w", newline="\n") as f:
    f.write('<?xml version="1.0" encoding="UTF-8"?>\n<Workspace\n   version = "1.0">\n   <FileRef\n      location = "self:">\n   </FileRef>\n</Workspace>\n')
with open(os.path.join(proj_dir, "project.xcworkspace", "xcshareddata", "IDEWorkspaceChecks.plist"), "w", newline="\n") as f:
    f.write('<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n<plist version="1.0">\n<dict>\n\t<key>IDEDidComputeMac32BitWarning</key>\n\t<true/>\n</dict>\n</plist>\n')


def buildable(target_id, product, name):
    return f'''<BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{target_id}"
               BuildableName = "{product}"
               BlueprintName = "{name}"
               ReferencedContainer = "container:{APP}.xcodeproj">
            </BuildableReference>'''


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
            {buildable(APP_TARGET, APP + ".app", APP)}
         </BuildActionEntry>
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
            {buildable(TEST_TARGET, TESTS + ".xctest", TESTS)}
         </TestableReference>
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
         {buildable(APP_TARGET, APP + ".app", APP)}
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction
      buildConfiguration = "Release"
      shouldUseLaunchSchemeArgsEnv = "YES"
      savedToolIdentifier = ""
      useCustomWorkingDirectory = "NO"
      debugDocumentVersioning = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         {buildable(APP_TARGET, APP + ".app", APP)}
      </BuildableProductRunnable>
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
with open(os.path.join(proj_dir, "xcshareddata", "xcschemes", f"{APP}.xcscheme"), "w", newline="\n") as f:
    f.write(scheme)

print(f"Wrote {APP}.xcodeproj with {len(app_sources)} app sources and {len(test_sources)} test sources.")
