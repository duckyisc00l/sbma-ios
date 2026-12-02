SUMMARY: FAIL. launched, still running, crash reports 0, steps 4 ok / 1 failed, expects 0 passed / 0 failed

app: com.duckyisc00l.sbmethaddiction (SBMethAddiction)
simulator: iPhone 17 A6703320-223E-45AD-9A81-05D07BD09591
Mach-O 64-bit executable x86_64
com.duckyisc00l.sbmethaddiction: 15007
launched (try 1)
## input steps
input tool: axe 1.6.0
screen: 402x874 points (steps may give X and Y in points or as 50%)
shot a0-launch
shot a1-menu
hold 87% 16% 0.3s
shot c2-loading
shot d-game
shot d2-game
hold 28% 14.3% 3.0s FAILED: /Users/runner/work/sbma-ios/sbma-ios/ci/sim/run.sh: line 14: 23012 Alarm clock: 14         perl -e 'alarm shift; exec @ARGV or exit 127' "$s" "$@"
shot e-walked
swipe 60%,70% -> 60%,55%
shot f-looked
hold 20% 78.2% 0.3s
shot g-punch
hold 43.6% 78.7% 0.3s
shot h-meth
recording: sim-steps.mp4, sim-steps.gif, sim-sheet.png (contact sheet; frames: 24 from recording)
## input errors (last lines)
/Users/runner/work/sbma-ios/sbma-ios/ci/sim/run.sh: line 14: 23012 Alarm clock: 14         perl -e 'alarm shift; exec @ARGV or exit 127' "$s" "$@"
RESULT: still running after 40s
/Users/runner/work/sbma-ios/sbma-ios/out/sim/app-game-log.txt
/Users/runner/work/sbma-ios/sbma-ios/out/sim/app-godot.log
## first distinct errors (app output, then system log)
sim-console.log:3: objc[15007]: Class AKAlertImageURLProvider is implemented in both /Library/Developer/CoreSimulator/Volumes/iOS_23F77/Library/Developer/CoreSimulator/Profiles/Runtimes/iOS 26.5.simruntime/Contents/Resources/RuntimeRoot/System/Library/PrivateFrameworks/AuthKit.framework/AuthKit (0x126209f40) and /Library/Developer/CoreSimulator/Volumes/iOS_23F77/Library/Developer/CoreSimulator/Profiles/Runtimes/iOS 
sim-console.log:4: objc[15007]: Class AKBiometricRatchetUtility is implemented in both /Library/Developer/CoreSimulator/Volumes/iOS_23F77/Library/Developer/CoreSimulator/Profiles/Runtimes/iOS 26.5.simruntime/Contents/Resources/RuntimeRoot/System/Library/PrivateFrameworks/AuthKit.framework/AuthKit (0x12620bf48) and /Library/Developer/CoreSimulator/Volumes/iOS_23F77/Library/Developer/CoreSimulator/Profiles/Runtimes/iO
sim-console.log:5: objc[15007]: Class UIAccessibilityLoaderWebShared is implemented in both /Library/Developer/CoreSimulator/Volumes/iOS_23F77/Library/Developer/CoreSimulator/Profiles/Runtimes/iOS 26.5.simruntime/Contents/Resources/RuntimeRoot/System/Library/AccessibilityBundles/WebCore.axbundle/WebCore (0x1bde11328) and /Library/Developer/CoreSimulator/Volumes/iOS_23F77/Library/Developer/CoreSimulator/Profiles/Runt
## last lines of the app's output
2026-12-02 16:05:00.141 SBMethAddiction[15007:47409] Warning: Unable to create restoration in progress marker file
2026-12-02 16:05:13.155 SBMethAddiction[15007:47409] Setting up an OpenGL ES 3.0 context.
objc[15007]: Class AKAlertImageURLProvider is implemented in both /Library/Developer/CoreSimulator/Volumes/iOS_23F77/Library/Developer/CoreSimulator/Profiles/Runtimes/iOS 26.5.simruntime/Contents/Resources/RuntimeRoot/System/Library/PrivateFrameworks/AuthKit.framework/AuthKit (0x126209f40) and /Library/Developer/CoreSimulator/Volumes/iOS_23F77/Library/Developer/CoreSimulator/Profiles/Runtimes/iOS 26.5.simruntime/Contents/Resources/RuntimeRoot/System/Library/PrivateFrameworks/AuthKitUI.framework/AuthKitUI (0x19575e170). This may cause spurious casting failures and mysterious crashes. One of the duplicates must be removed or renamed.
objc[15007]: Class AKBiometricRatchetUtility is implemented in both /Library/Developer/CoreSimulator/Volumes/iOS_23F77/Library/Developer/CoreSimulator/Profiles/Runtimes/iOS 26.5.simruntime/Contents/Resources/RuntimeRoot/System/Library/PrivateFrameworks/AuthKit.framework/AuthKit (0x12620bf48) and /Library/Developer/CoreSimulator/Volumes/iOS_23F77/Library/Developer/CoreSimulator/Profiles/Runtimes/iOS 26.5.simruntime/Contents/Resources/RuntimeRoot/System/Library/PrivateFrameworks/AuthKitUI.framework/AuthKitUI (0x19575e1e8). This may cause spurious casting failures and mysterious crashes. One of the duplicates must be removed or renamed.
objc[15007]: Class UIAccessibilityLoaderWebShared is implemented in both /Library/Developer/CoreSimulator/Volumes/iOS_23F77/Library/Developer/CoreSimulator/Profiles/Runtimes/iOS 26.5.simruntime/Contents/Resources/RuntimeRoot/System/Library/AccessibilityBundles/WebCore.axbundle/WebCore (0x1bde11328) and /Library/Developer/CoreSimulator/Volumes/iOS_23F77/Library/Developer/CoreSimulator/Profiles/Runtimes/iOS 26.5.simruntime/Contents/Resources/RuntimeRoot/System/Library/AccessibilityBundles/WebKit.axbundle/WebKit (0x1be2ee398). This may cause spurious casting failures and mysterious crashes. One of the duplicates must be removed or renamed.
## app's system log (last lines, full in sim-applog.log)
