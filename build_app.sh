#!/bin/bash

# ========= USER CONFIGURABLE VARIABLES =========

# Choose ONE: Set either PROJECT_PATH or WORKSPACE_PATH (not both)
PROJECT_PATH="pushpop.xcodeproj"
WORKSPACE_PATH=""  # e.g., "YourWorkspace.xcworkspace"

SCHEME="pushpop" # pushpop
CONFIGURATION="Debug"          # or "Release"
SDK="macosx"                   # macOS SDK
DESTINATION="generic/platform=macOS"  # macOS destination
DERIVED_DATA="./build"

# ========= END USER CONFIGURATION =============

# ========= COMMAND LINE OPTIONS ===============

VERBOSE=false
CLEAN_BUILD=false
OPEN_APP=false
SHOW_HELP=false

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            SHOW_HELP=true
            shift
            ;;
        -v|--verbose)
            VERBOSE=true
            shift
            ;;
        -rm|--clean)
            CLEAN_BUILD=true
            shift
            ;;
        -o|--open)
            OPEN_APP=true
            shift
            ;;
        *)
            echo "Unknown option: $1"
            echo "Use -h for help"
            exit 1
            ;;
    esac
done

# Show help if requested
if [[ "$SHOW_HELP" == true ]]; then
    echo "pushpop Build Script"
    echo "===================="
    echo ""
    echo "This script builds the pushpop macOS application using xcodebuild."
    echo ""
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -h, --help     Show this help message and exit"
    echo "  -v, --verbose  Enable verbose output (show full build log)"
    echo "  -rm, --clean   Delete existing build directory and start fresh"
    echo "  -o, --open     Open the app after successful build"
    echo ""
    echo "Configuration:"
    echo "  Project:       $PROJECT_PATH"
    echo "  Scheme:        $SCHEME"
    echo "  Configuration: $CONFIGURATION"
    echo "  SDK:           $SDK"
    echo "  Build Path:    $DERIVED_DATA"
    echo ""
    exit 0
fi

# ========= INTERNAL LOGIC ======================

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_verbose() {
    if [[ "$VERBOSE" == true ]]; then
        echo -e "${BLUE}[VERBOSE]${NC} $1"
    fi
}

# Clean build directory if requested
if [[ "$CLEAN_BUILD" == true ]]; then
    print_status "Cleaning build directory..."
    if [[ -d "$DERIVED_DATA" ]]; then
        rm -rf "$DERIVED_DATA"
        print_success "Build directory cleaned"
    else
        print_warning "Build directory does not exist, nothing to clean"
    fi
fi

# Validate input
if [[ -z "$SCHEME" ]]; then
    print_error "Scheme must be specified."
    exit 1
fi

# Build base command
CMD="xcodebuild"
if [[ -n "$WORKSPACE_PATH" ]]; then
    CMD+=" -workspace \"$WORKSPACE_PATH\""
elif [[ -n "$PROJECT_PATH" ]]; then
    CMD+=" -project \"$PROJECT_PATH\""
else
    print_error "Either PROJECT_PATH or WORKSPACE_PATH must be set."
    exit 1
fi

CMD+=" -scheme \"$SCHEME\""
CMD+=" -configuration \"$CONFIGURATION\""
CMD+=" -sdk \"$SDK\""
CMD+=" -destination \"$DESTINATION\""
CMD+=" -derivedDataPath \"$DERIVED_DATA\""
CMD+=" CODE_SIGN_IDENTITY=\"\" CODE_SIGNING_REQUIRED=NO"
CMD+=" clean build"

# Create a temporary file for build output
TEMP_LOG=$(mktemp)

print_status "Building pushpop ($CONFIGURATION)..."
echo -e "${BLUE}Project:${NC} $PROJECT_PATH"
echo -e "${BLUE}Scheme:${NC} $SCHEME"
echo -e "${BLUE}Configuration:${NC} $CONFIGURATION"
if [[ "$VERBOSE" == true ]]; then
    echo -e "${BLUE}Command:${NC} $CMD"
fi
echo ""

# Run the build command and capture output
if [[ "$VERBOSE" == true ]]; then
    print_verbose "Running build command with live output..."
    eval $CMD | tee "$TEMP_LOG"
    BUILD_RESULT=${PIPESTATUS[0]}
else
    eval $CMD > "$TEMP_LOG" 2>&1
    BUILD_RESULT=$?
fi

# Process the output to show only relevant information
if [[ $BUILD_RESULT -eq 0 ]]; then
    print_success "Build completed successfully!"
    
    # Show build summary if available
    if grep -q "BUILD SUCCEEDED" "$TEMP_LOG"; then
        echo ""
        grep -A 2 -B 2 "BUILD SUCCEEDED" "$TEMP_LOG" | sed 's/^/  /'
    fi
    
    if [[ "$VERBOSE" == true ]]; then
        print_verbose "Build artifacts location: $DERIVED_DATA"
    fi
    
    # Open the app if requested
    if [[ "$OPEN_APP" == true ]]; then
        # Find the built app
        APP_PATH="$DERIVED_DATA/Build/Products/$CONFIGURATION/$SCHEME.app"
        
        if [[ -d "$APP_PATH" ]]; then
            print_status "Opening $SCHEME.app..."
            open "$APP_PATH"
            print_success "App launched successfully!"
        else
            print_warning "Could not find built app at: $APP_PATH"
            print_warning "You may need to locate and open the app manually"
        fi
    fi
else
    print_error "Build failed!"
    echo ""
    
    # Extract and display errors, warnings, and relevant information
    echo -e "${RED}Build Errors:${NC}"
    echo "=============="
    
    # Show compilation errors
    grep -E "(error:|warning:|note:)" "$TEMP_LOG" | while read -r line; do
        if [[ $line == *"error:"* ]]; then
            echo -e "${RED}$line${NC}"
        elif [[ $line == *"warning:"* ]]; then
            echo -e "${YELLOW}$line${NC}"
        else
            echo "$line"
        fi
    done
    
    # Show build failure summary
    if grep -q "BUILD FAILED" "$TEMP_LOG"; then
        echo ""
        echo -e "${RED}Build Summary:${NC}"
        echo "=============="
        grep -A 5 -B 1 "BUILD FAILED" "$TEMP_LOG" | sed 's/^/  /'
    fi
    
    # Show the last few lines of output for context (unless verbose mode already showed everything)
    if [[ "$VERBOSE" != true ]]; then
        echo ""
        echo -e "${YELLOW}Last build output:${NC}"
        echo "=================="
        tail -10 "$TEMP_LOG" | sed 's/^/  /'
    fi
    
    if [[ "$VERBOSE" == true ]]; then
        print_verbose "Full build log is available above"
    else
        print_warning "Use -v flag for verbose output to see full build log"
    fi
fi

# Clean up
rm -f "$TEMP_LOG"

# Exit with the build result
exit $BUILD_RESULT