#!/bin/bash
# Claude Code Install Script
# Usage: curl -fsSL https://claude.ai/install.sh | bash
#
# This script installs Claude Code, Anthropic's official CLI for Claude.
# It detects your operating system and architecture, then installs the
# appropriate version using npm.
#
# Requirements:
#   - Node.js 18+ and npm
#
# Environment variables:
#   CLAUDE_INSTALL_DIR - Custom installation directory (default: uses npm global)
#   CLAUDE_VERSION     - Specific version to install (default: latest)

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
NC='\033[0m' # No Color

# Minimum required Node.js version
MIN_NODE_VERSION=18

print_banner() {
    echo -e "${BLUE}${BOLD}"
    cat << 'EOF'

   _____ _                 _        _____          _
  / ____| |               | |      / ____|        | |
 | |    | | __ _ _   _  __| | ___ | |     ___   __| | ___
 | |    | |/ _` | | | |/ _` |/ _ \| |    / _ \ / _` |/ _ \
 | |____| | (_| | |_| | (_| |  __/| |___| (_) | (_| |  __/
  \_____|_|\__,_|\__,_|\__,_|\___| \_____\___/ \__,_|\___|

EOF
    echo -e "${NC}"
}

info() {
    echo -e "${BLUE}info${NC}: $1"
}

success() {
    echo -e "${GREEN}success${NC}: $1"
}

warn() {
    echo -e "${YELLOW}warn${NC}: $1"
}

error() {
    echo -e "${RED}error${NC}: $1"
    exit 1
}

# Detect operating system
detect_os() {
    local os
    os="$(uname -s)"
    case "$os" in
        Linux*)  echo "linux" ;;
        Darwin*) echo "macos" ;;
        MINGW*|MSYS*|CYGWIN*) echo "windows" ;;
        *)       echo "unknown" ;;
    esac
}

# Detect architecture
detect_arch() {
    local arch
    arch="$(uname -m)"
    case "$arch" in
        x86_64|amd64)  echo "x64" ;;
        arm64|aarch64) echo "arm64" ;;
        armv7l)        echo "arm" ;;
        *)             echo "unknown" ;;
    esac
}

# Check if a command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Compare version numbers
# Returns 0 if $1 >= $2, 1 otherwise
version_gte() {
    local v1="${1%%.*}"
    local v2="${2%%.*}"
    [ "$v1" -ge "$v2" ] 2>/dev/null
}

# Get Node.js major version
get_node_version() {
    node --version 2>/dev/null | sed 's/^v//' | cut -d. -f1
}

# Check Node.js installation and version
check_node() {
    if ! command_exists node; then
        return 1
    fi

    local node_version
    node_version=$(get_node_version)

    if ! version_gte "$node_version" "$MIN_NODE_VERSION"; then
        return 2
    fi

    return 0
}

# Check npm installation
check_npm() {
    command_exists npm
}

# Install Node.js instructions
print_node_install_instructions() {
    local os="$1"

    echo ""
    echo -e "${BOLD}To install Node.js:${NC}"
    echo ""

    case "$os" in
        macos)
            echo "  Using Homebrew:"
            echo "    brew install node"
            echo ""
            echo "  Or download from:"
            echo "    https://nodejs.org/"
            ;;
        linux)
            echo "  Using NodeSource (recommended):"
            echo "    curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -"
            echo "    sudo apt-get install -y nodejs"
            echo ""
            echo "  Or using nvm:"
            echo "    curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.0/install.sh | bash"
            echo "    nvm install 20"
            echo ""
            echo "  Or download from:"
            echo "    https://nodejs.org/"
            ;;
        windows)
            echo "  Download from:"
            echo "    https://nodejs.org/"
            echo ""
            echo "  Or using winget:"
            echo "    winget install OpenJS.NodeJS"
            ;;
        *)
            echo "  Download from:"
            echo "    https://nodejs.org/"
            ;;
    esac
    echo ""
}

# Install Claude Code via npm
install_claude_code() {
    local version="${CLAUDE_VERSION:-latest}"
    local package="@anthropic-ai/claude-code"

    if [ "$version" != "latest" ]; then
        package="${package}@${version}"
    fi

    info "Installing Claude Code${version:+ (${version})}..."

    # Check if we need sudo for global npm install
    local npm_prefix
    npm_prefix=$(npm config get prefix 2>/dev/null || echo "")

    local use_sudo=false
    if [ -n "$npm_prefix" ] && [ ! -w "$npm_prefix" ]; then
        use_sudo=true
    fi

    if [ "$use_sudo" = true ]; then
        warn "Global npm directory requires elevated permissions"
        info "Running: sudo npm install -g ${package}"
        sudo npm install -g "$package"
    else
        info "Running: npm install -g ${package}"
        npm install -g "$package"
    fi
}

# Verify installation
verify_installation() {
    if command_exists claude; then
        local version
        version=$(claude --version 2>/dev/null || echo "unknown")
        success "Claude Code installed successfully!"
        echo ""
        echo -e "  Version: ${BOLD}${version}${NC}"
        echo -e "  Location: ${BOLD}$(which claude)${NC}"
        echo ""
        echo -e "${BOLD}Get started:${NC}"
        echo "  Run 'claude' to start an interactive session"
        echo "  Run 'claude --help' for usage information"
        echo ""
        echo -e "${BOLD}Documentation:${NC}"
        echo "  https://docs.anthropic.com/claude-code"
        echo ""
        return 0
    else
        return 1
    fi
}

# Main installation function
main() {
    print_banner

    local os arch
    os=$(detect_os)
    arch=$(detect_arch)

    info "Detected OS: ${os}"
    info "Detected architecture: ${arch}"
    echo ""

    # Check for unsupported platforms
    if [ "$os" = "unknown" ]; then
        error "Unsupported operating system: $(uname -s)"
    fi

    if [ "$os" = "windows" ]; then
        warn "Windows detected. For best results, use WSL2 or Git Bash."
        echo ""
    fi

    # Check Node.js
    info "Checking Node.js installation..."

    check_node
    local node_status=$?

    case $node_status in
        0)
            success "Node.js $(node --version) is installed"
            ;;
        1)
            error "Node.js is not installed. Node.js ${MIN_NODE_VERSION}+ is required.$(print_node_install_instructions "$os")"
            ;;
        2)
            error "Node.js $(node --version) is too old. Node.js ${MIN_NODE_VERSION}+ is required.$(print_node_install_instructions "$os")"
            ;;
    esac

    # Check npm
    if ! check_npm; then
        error "npm is not installed. Please install Node.js with npm."
    fi

    success "npm $(npm --version) is installed"
    echo ""

    # Install Claude Code
    install_claude_code
    echo ""

    # Verify installation
    if ! verify_installation; then
        echo ""
        warn "Installation completed but 'claude' command not found in PATH"
        echo ""
        echo "You may need to:"
        echo "  1. Restart your terminal"
        echo "  2. Add npm global bin directory to your PATH:"
        echo "     export PATH=\"\$(npm config get prefix)/bin:\$PATH\""
        echo ""
    fi
}

# Run main function
main "$@"
