#!/bin/bash

# Apache Airflow Docker Setup - Phase 1: Prerequisites Installation
# This script installs all prerequisites needed for Breeze Docker approach

set -e  # Exit on any error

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

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_header() {
    echo -e "\n${BLUE}=== $1 ===${NC}\n"
}

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to check system requirements
check_system_requirements() {
    print_header "Checking System Requirements"

    # Check OS
    if [[ "$OSTYPE" == "darwin"* ]]; then
        print_success "Running on macOS ✓"
    else
        print_warning "This script is optimized for macOS. Some commands may need adjustment for other systems."
    fi

    # Check available memory (macOS)
    if [[ "$OSTYPE" == "darwin"* ]]; then
        MEMORY_GB=$(( $(sysctl -n hw.memsize) / 1024 / 1024 / 1024 ))
        if [ "$MEMORY_GB" -ge 4 ]; then
            print_success "Memory: ${MEMORY_GB}GB (minimum 4GB required) ✓"
        else
            print_error "Insufficient memory: ${MEMORY_GB}GB. Minimum 4GB required for Breeze."
            exit 1
        fi
    fi

    # Check available disk space
    AVAILABLE_SPACE=$(df -h . | awk 'NR==2 {print $4}' | sed 's/G.*//')
    if [ "$AVAILABLE_SPACE" -ge 40 ]; then
        print_success "Disk space: ${AVAILABLE_SPACE}GB available (minimum 40GB required) ✓"
    else
        print_warning "Available disk space: ${AVAILABLE_SPACE}GB. Recommended minimum is 40GB."
    fi
}

# Function to install Homebrew if not present
install_homebrew() {
    if ! command_exists brew; then
        print_status "Installing Homebrew..."
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

        # Add Homebrew to PATH for Apple Silicon Macs
        if [[ $(uname -m) == "arm64" ]]; then
            echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zshrc
            eval "$(/opt/homebrew/bin/brew shellenv)"
        fi

        print_success "Homebrew installed successfully ✓"
    else
        print_success "Homebrew already installed ✓"
    fi
}

# Function to start Docker Desktop
start_docker_desktop() {
    print_status "Starting Docker Desktop..."

    # Start Docker Desktop application
    open -a Docker

    print_status "Waiting for Docker Desktop to start..."

    # Wait for Docker to be ready (max 120 seconds)
    local max_attempts=60
    local attempt=0

    while [ $attempt -lt $max_attempts ]; do
        if docker info >/dev/null 2>&1; then
            print_success "Docker Desktop is now running ✓"
            return 0
        fi

        # Show progress dots
        if [ $((attempt % 5)) -eq 0 ]; then
            print_status "Still waiting for Docker Desktop... (${attempt}/120 seconds)"
        fi

        sleep 2
        attempt=$((attempt + 1))
    done

    print_error "Docker Desktop failed to start within 120 seconds."
    print_error "Please start Docker Desktop manually and re-run this script."
    exit 1
}

# Function to install Docker Desktop
install_docker() {
    print_header "Installing Docker Desktop"

    if command_exists docker; then
        print_success "Docker already installed ✓"
        docker --version
    else
        print_status "Docker not found. Please install Docker Desktop manually:"
        print_status "1. Go to https://www.docker.com/products/docker-desktop/"
        print_status "2. Download Docker Desktop for macOS"
        print_status "3. Install and start Docker Desktop"
        print_status "4. Re-run this script after Docker is installed"
        exit 1
    fi

    # Check if Docker is running
    if docker info >/dev/null 2>&1; then
        print_success "Docker is running ✓"
    else
        print_warning "Docker is installed but not running. Attempting to start Docker Desktop..."
        start_docker_desktop
    fi

    # Check Docker Compose
    if docker compose version >/dev/null 2>&1; then
        print_success "Docker Compose is available ✓"
        docker compose version
    else
        print_error "Docker Compose not found. Please ensure you have a recent version of Docker Desktop."
        exit 1
    fi
}

# Function to install uv
install_uv() {
    print_header "Installing uv (Python Package Manager)"

    if command_exists uv; then
        print_success "uv already installed ✓"
        uv --version
    else
        print_status "Installing uv..."
        curl -LsSf https://astral.sh/uv/install.sh | sh

        # Add uv to PATH for current session - check both possible locations
        if [[ -f "$HOME/.local/bin/uv" ]]; then
            export PATH="$HOME/.local/bin:$PATH"
            UV_PATH="$HOME/.local/bin"
        elif [[ -f "$HOME/.cargo/bin/uv" ]]; then
            export PATH="$HOME/.cargo/bin:$PATH"
            UV_PATH="$HOME/.cargo/bin"
        else
            print_error "uv binary not found in expected locations."
            exit 1
        fi

        # Add to shell profile
        SHELL_RC=""
        if [[ $SHELL == */zsh ]]; then
            SHELL_RC="$HOME/.zshrc"
        elif [[ $SHELL == */bash ]]; then
            SHELL_RC="$HOME/.bashrc"
        fi

        if [[ -n "$SHELL_RC" ]]; then
            # Check if PATH is already configured for uv
            if ! grep -q "$UV_PATH" "$SHELL_RC" 2>/dev/null; then
                echo "" >> "$SHELL_RC"
                echo "# Add uv to PATH" >> "$SHELL_RC"
                echo "export PATH=\"$UV_PATH:\$PATH\"" >> "$SHELL_RC"
                print_status "Added uv to PATH in $SHELL_RC"
            fi
        fi

        # Verify installation
        if command_exists uv; then
            print_success "uv installed successfully ✓"
            uv --version
        else
            print_error "Failed to install uv. Please check the installation manually."
            print_status "uv should be available at: $UV_PATH/uv"
            exit 1
        fi
    fi
}

# Function to install system dependencies
install_system_dependencies() {
    print_header "Installing System Dependencies"

    # Ensure Homebrew is available
    install_homebrew

    # Install libxml2
    if brew list libxml2 >/dev/null 2>&1; then
        print_success "libxml2 already installed ✓"
    else
        print_status "Installing libxml2..."
        brew install libxml2
        print_success "libxml2 installed ✓"
    fi

    # Install graphviz (optional but recommended)
    if brew list graphviz >/dev/null 2>&1; then
        print_success "graphviz already installed ✓"
    else
        print_status "Installing graphviz..."
        brew install graphviz
        print_success "graphviz installed ✓"
    fi
}

# Function to configure shell settings
configure_shell() {
    print_header "Configuring Shell Settings"

    # Increase file descriptor limit for macOS
    SHELL_RC=""
    if [[ $SHELL == */zsh ]]; then
        SHELL_RC="$HOME/.zshrc"
    elif [[ $SHELL == */bash ]]; then
        SHELL_RC="$HOME/.bashrc"
    fi

    if [[ -n "$SHELL_RC" ]]; then
        # Check if ulimit setting already exists
        if grep -q "ulimit -n 2048" "$SHELL_RC" 2>/dev/null; then
            print_success "File descriptor limit already configured ✓"
        else
            print_status "Setting file descriptor limit to 2048..."
            echo "" >> "$SHELL_RC"
            echo "# Increase file descriptor limit for Airflow development" >> "$SHELL_RC"
            echo "ulimit -n 2048" >> "$SHELL_RC"
            print_success "File descriptor limit configured ✓"
        fi

        # Apply the setting for current session
        ulimit -n 2048
        print_status "Applied file descriptor limit for current session"
    else
        print_warning "Could not determine shell configuration file. Please manually add 'ulimit -n 2048' to your shell profile."
    fi
}

# Function to run verification tests
run_verification() {
    print_header "Running Verification Tests"

    # Test Docker
    print_status "Testing Docker..."
    if docker run --rm hello-world >/dev/null 2>&1; then
        print_success "Docker test passed ✓"
    else
        print_error "Docker test failed. Please check Docker installation."
        exit 1
    fi

    # Test Docker Compose
    print_status "Testing Docker Compose..."
    if docker compose version >/dev/null 2>&1; then
        print_success "Docker Compose test passed ✓"
    else
        print_error "Docker Compose test failed."
        exit 1
    fi

    # Test uv
    print_status "Testing uv..."
    if uv --version >/dev/null 2>&1; then
        print_success "uv test passed ✓"
    else
        print_error "uv test failed."
        exit 1
    fi

    # Check file descriptor limit
    CURRENT_LIMIT=$(ulimit -n)
    if [ "$CURRENT_LIMIT" -ge 2048 ]; then
        print_success "File descriptor limit: $CURRENT_LIMIT ✓"
    else
        print_warning "File descriptor limit: $CURRENT_LIMIT (recommended: 2048)"
        print_status "Please restart your terminal or run 'source ~/.zshrc' (or ~/.bashrc)"
    fi
}

# Function to display next steps
show_next_steps() {
    print_header "Phase 1 Complete - Next Steps"

    echo -e "${GREEN}✅ All prerequisites have been installed successfully!${NC}\n"

    echo -e "${BLUE}Next steps:${NC}"
    echo "1. Restart your terminal or run: source ~/.zshrc"
    echo "2. Navigate to the Airflow project directory:"
    echo "   cd /Users/francofilippi/Documents/Projects/windsurf_project/airflow"
    echo "3. Run Phase 2 script to setup Breeze"
    echo ""
    echo -e "${YELLOW}Installed components:${NC}"
    echo "• Docker Desktop (with Docker Compose)"
    echo "• uv (Python package manager)"
    echo "• libxml2 (system dependency)"
    echo "• graphviz (system dependency)"
    echo "• Configured file descriptor limit"
    echo ""
    echo -e "${BLUE}Port availability check:${NC}"
    echo "Make sure these ports are available for Airflow:"
    echo "• 28080 (Web UI)"
    echo "• 25433 (PostgreSQL)"
    echo "• 26379 (Redis)"
    echo "• 12322 (SSH)"
}

# Main execution
main() {
    echo -e "${BLUE}"
    echo "╔═══════════════════════════════════════════════════════════════╗"
    echo "║              Apache Airflow Docker Setup                     ║"
    echo "║                   Phase 1: Prerequisites                     ║"
    echo "╚═══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"

    check_system_requirements
    install_docker
    install_uv
    install_system_dependencies
    configure_shell
    run_verification
    show_next_steps

    print_success "Phase 1 completed successfully! 🎉"
}

# Run main function
main "$@"
