#!/bin/bash

# USTH Secure - Test Runner Script
# Usage: ./scripts/test.sh [option]

set -e

GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}   USTH Secure Chat - Test Suite${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

# Function to run tests
run_test() {
    local test_name=$1
    local test_path=$2

    echo -e "${YELLOW}▶ Running: ${test_name}${NC}"
    echo ""

    if flutter test "$test_path" --reporter expanded; then
        echo -e "${GREEN}✓ ${test_name} PASSED${NC}"
        echo ""
        return 0
    else
        echo -e "${RED}✗ ${test_name} FAILED${NC}"
        echo ""
        return 1
    fi
}

# Main test execution
case "${1:-all}" in
    "encryption"|"enc")
        echo "Testing Encryption System..."
        run_test "Encryption Service" "test/core/security/encryption_service_test.dart"
        ;;

    "models"|"m")
        echo "Testing Data Models..."
        run_test "WebSocket Models" "test/data/models/websocket/encrypted_payload_test.dart"
        ;;

    "repository"|"repo"|"r")
        echo "Testing Repositories..."
        echo -e "${YELLOW}Generating mocks first...${NC}"
        flutter pub run build_runner build --delete-conflicting-outputs
        echo ""
        run_test "Auth Repository" "test/data/repositories/auth_repository_test.dart"
        ;;

    "coverage"|"cov"|"c")
        echo "Running tests with coverage..."
        flutter test --coverage
        echo ""
        echo -e "${GREEN}Generating HTML coverage report...${NC}"
        if command -v genhtml &> /dev/null; then
            genhtml coverage/lcov.info -o coverage/html
            echo -e "${GREEN}✓ Coverage report generated at: coverage/html/index.html${NC}"
        else
            echo -e "${YELLOW}⚠ genhtml not found. Install lcov to generate HTML reports.${NC}"
            echo -e "  Ubuntu/Debian: sudo apt-get install lcov"
            echo -e "  macOS: brew install lcov"
        fi
        ;;

    "quick"|"q")
        echo "Quick test (encryption only)..."
        run_test "Encryption" "test/core/security/encryption_service_test.dart"
        ;;

    "watch"|"w")
        echo "Running tests in watch mode..."
        flutter test --watch
        ;;

    "all")
        echo "Running ALL tests..."
        echo ""

        # Run encryption tests
        run_test "Encryption Service" "test/core/security/encryption_service_test.dart"

        # Run model tests
        run_test "WebSocket Models" "test/data/models/websocket/encrypted_payload_test.dart"

        # Generate mocks and run repository tests
        echo -e "${YELLOW}Generating mocks...${NC}"
        flutter pub run build_runner build --delete-conflicting-outputs > /dev/null 2>&1
        echo ""
        run_test "Auth Repository" "test/data/repositories/auth_repository_test.dart"

        echo ""
        echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
        echo -e "${GREEN}   All tests completed!${NC}"
        echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
        ;;

    "help"|"h"|"-h"|"--help")
        echo "Usage: ./scripts/test.sh [option]"
        echo ""
        echo "Options:"
        echo "  all              Run all tests (default)"
        echo "  encryption, enc  Test encryption system only"
        echo "  models, m        Test data models only"
        echo "  repository, r    Test repositories only"
        echo "  coverage, c      Run with coverage report"
        echo "  quick, q         Quick test (encryption only)"
        echo "  watch, w         Run in watch mode"
        echo "  help, h          Show this help"
        echo ""
        echo "Examples:"
        echo "  ./scripts/test.sh                # Run all tests"
        echo "  ./scripts/test.sh encryption     # Test encryption only"
        echo "  ./scripts/test.sh coverage       # Generate coverage report"
        ;;

    *)
        echo -e "${RED}Unknown option: $1${NC}"
        echo "Run './scripts/test.sh help' for usage information"
        exit 1
        ;;
esac
