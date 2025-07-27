#!/bin/bash

# ========= USER CONFIGURABLE VARIABLES =========

# Choose ONE: Set either PROJECT_PATH or WORKSPACE_PATH (not both)
PROJECT_PATH="pushpop.xcodeproj"
WORKSPACE_PATH=""  # e.g., "YourWorkspace.xcworkspace"

SCHEME="pushpop"
CONFIGURATION="Debug"          # or "Release"
SDK="macosx"                   # macOS SDK
DESTINATION="generic/platform=macOS"  # macOS destination
DERIVED_DATA="./build"

# Enable or disable xcpretty (if installed)
USE_XCPRETTY=true

# ========= END USER CONFIGURATION =============

# ========= INTERNAL LOGIC ======================

# Validate input
if [[ -z "$SCHEME" ]]; then
  echo "[ERROR] Scheme must be specified."
  exit 1
fi

# Build base command
CMD="xcodebuild"
if [[ -n "$WORKSPACE_PATH" ]]; then
  CMD+=" -workspace \"$WORKSPACE_PATH\""
elif [[ -n "$PROJECT_PATH" ]]; then
  CMD+=" -project \"$PROJECT_PATH\""
else
  echo "[ERROR] Either PROJECT_PATH or WORKSPACE_PATH must be set."
  exit 1
fi

CMD+=" -scheme \"$SCHEME\""
CMD+=" -configuration \"$CONFIGURATION\""
CMD+=" -sdk \"$SDK\""
CMD+=" -destination \"$DESTINATION\""
CMD+=" -derivedDataPath \"$DERIVED_DATA\""
CMD+=" clean build"

# Run the build command
echo "[INFO] Running build for pushpop macOS app..."
if $USE_XCPRETTY && command -v xcpretty &> /dev/null; then
  eval $CMD | xcpretty
else
  eval $CMD
fi

# Check result
if [[ $? -ne 0 ]]; then
  echo "[ERROR] Build failed."
  exit 1
else
  echo "[SUCCESS] Build completed successfully."
fi