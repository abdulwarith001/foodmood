# SETUP.md — FoodMood

## Requirements
- macOS with Xcode 16+ (verified with Xcode 27)
- Optional: [XcodeGen](https://github.com/yonaskolb/XcodeGen) only if regenerating `FoodMood.xcodeproj` from `project.yml`

## Local Signing (Free Apple ID Works)
`Config/Base.xcconfig` contains safe placeholder signing defaults. Create `Config/Local.xcconfig` (gitignored):

```xcconfig
DEVELOPMENT_TEAM = YOUR_TEAM_ID
FOODMOOD_BUNDLE_ID = com.yourname.foodmood
FOODMOOD_TESTS_BUNDLE_ID = com.yourname.foodmood.tests
```

Open `FoodMood.xcodeproj`, select your iPhone, and run.

## Command-Line Verification
```bash
# Regenerate project (if project.yml changes)
xcodegen generate

# Build iOS app without signing
xcodebuild -project FoodMood.xcodeproj -scheme FoodMood -configuration Debug -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build

# Run unit tests on simulator
xcodebuild -project FoodMood.xcodeproj -scheme FoodMood -configuration Debug -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```
