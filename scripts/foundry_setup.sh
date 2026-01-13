#!/bin/bash

################################################################################
# Foundry VTT Automated Setup Script for Raspberry Pi 5 / Linux
# Based on: https://foundryvtt.wiki/en/setup/linux-installation
################################################################################

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${SCRIPT_DIR}/foundry_config.sh"

################################################################################
# Helper Functions
################################################################################

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_section() {
    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}$1${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
}

check_root() {
    if [[ $EUID -eq 0 ]]; then
        log_error "This script should NOT be run as root!"
        log_error "Please run as a regular user with sudo privileges."
        exit 1
    fi
}

check_sudo() {
    if ! sudo -n true 2>/dev/null; then
        log_warning "This script requires sudo privileges."
        log_info "You may be prompted for your password."
        sudo -v
    fi
}

load_config() {
    if [[ ! -f "$CONFIG_FILE" ]]; then
        log_error "Configuration file not found: $CONFIG_FILE"
        log_error "Please ensure foundry_config.sh is in the same directory as this script."
        exit 1
    fi
    
    source "$CONFIG_FILE"
    
    if [[ "$CONFIG_LOADED" != "true" ]]; then
        log_error "Configuration file appears to be invalid."
        exit 1
    fi
    
    log_success "Configuration loaded successfully"
}

validate_config() {
    log_section "Validating Configuration"
    
    local has_errors=0
    
    # Check required settings
    if [[ -z "$FOUNDRY_DOWNLOAD_URL" ]]; then
        log_error "FOUNDRY_DOWNLOAD_URL is required!"
        log_error "Get the timed URL from: https://foundryvtt.com/me/licenses"
        has_errors=1
    fi
    
    if [[ -z "$FOUNDRY_USER" ]]; then
        log_error "FOUNDRY_USER is required!"
        has_errors=1
    fi
    
    # Set defaults for optional settings
    if [[ -z "$FOUNDRY_INSTALL_DIR" ]]; then
        FOUNDRY_INSTALL_DIR="/home/${FOUNDRY_USER}/foundry"
    fi
    
    if [[ -z "$FOUNDRY_DATA_DIR" ]]; then
        FOUNDRY_DATA_DIR="/home/${FOUNDRY_USER}/foundryuserdata"
    fi
    
    if [[ -z "$FOUNDRY_PORT" ]]; then
        FOUNDRY_PORT="30000"
    fi
    
    if [[ -z "$PM2_PROCESS_NAME" ]]; then
        PM2_PROCESS_NAME="foundry"
    fi
    
    if [[ -z "$NODEJS_VERSION" ]]; then
        NODEJS_VERSION="22"
    fi
    
    if [[ $has_errors -eq 1 ]]; then
        log_error "Configuration validation failed. Please fix the errors above."
        exit 1
    fi
    
    log_success "Configuration validated"
    
    # Display configuration summary
    log_info "Configuration Summary:"
    echo "  User: $FOUNDRY_USER"
    echo "  Install Dir: $FOUNDRY_INSTALL_DIR"
    echo "  Data Dir: $FOUNDRY_DATA_DIR"
    echo "  Port: $FOUNDRY_PORT"
    echo "  Domain: ${DOMAIN_NAME:-'None (will use self-signed cert)'}"
    echo "  Swapfile: ${CREATE_SWAPFILE:-no}"
    echo ""
}

################################################################################
# Setup Functions
################################################################################

create_user() {
    if [[ "$SKIP_USER_CREATION" == "yes" ]]; then
        log_info "Skipping user creation (SKIP_USER_CREATION=yes)"
        return
    fi
    
    log_section "Setting Up User: $FOUNDRY_USER"
    
    # Check if user already exists
    if id "$FOUNDRY_USER" &>/dev/null; then
        log_info "User $FOUNDRY_USER already exists, skipping creation"
        
        # Check if user is in sudoers
        if ! sudo -l -U "$FOUNDRY_USER" 2>/dev/null | grep -q "(ALL)"; then
            log_warning "User $FOUNDRY_USER may not have sudo privileges"
            read -p "Add $FOUNDRY_USER to sudo group? (y/n): " -n 1 -r
            echo
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                sudo usermod -aG sudo "$FOUNDRY_USER"
                log_success "Added $FOUNDRY_USER to sudo group"
            fi
        fi
        return
    fi
    
    # Create new user
    if [[ -z "$FOUNDRY_USER_PASSWORD" ]]; then
        log_info "Creating user $FOUNDRY_USER (you'll be prompted for a password)"
        sudo adduser "$FOUNDRY_USER"
    else
        log_info "Creating user $FOUNDRY_USER with provided password"
        sudo adduser --gecos "" "$FOUNDRY_USER" <<EOF
$FOUNDRY_USER_PASSWORD
$FOUNDRY_USER_PASSWORD
EOF
    fi
    
    # Add to sudoers
    sudo usermod -aG sudo "$FOUNDRY_USER"
    log_success "User $FOUNDRY_USER created and added to sudo group"
}

update_system() {
    if [[ "$SKIP_SYSTEM_UPDATE" == "yes" ]]; then
        log_info "Skipping system update (SKIP_SYSTEM_UPDATE=yes)"
        return
    fi
    
    log_section "Updating System Packages"
    
    sudo apt update
    sudo apt upgrade -y
    
    log_success "System updated"
}

install_nodejs() {
    if [[ "$SKIP_NODEJS_INSTALL" == "yes" ]]; then
        log_info "Skipping Node.js installation (SKIP_NODEJS_INSTALL=yes)"
        return
    fi
    
    log_section "Installing Node.js v${NODEJS_VERSION}"
    
    # Check if Node.js is already installed with correct version
    if command -v node &> /dev/null; then
        current_version=$(node --version | cut -d'v' -f2 | cut -d'.' -f1)
        if [[ "$current_version" -ge "$NODEJS_VERSION" ]]; then
            log_info "Node.js v${current_version} already installed (>= v${NODEJS_VERSION})"
            return
        fi
    fi
    
    # Install prerequisites
    sudo apt install -y ca-certificates curl gnupg
    
    # Add Node.js repository
    sudo mkdir -p /etc/apt/keyrings
    curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key | sudo gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg
    echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_${NODEJS_VERSION}.x nodistro main" | sudo tee /etc/apt/sources.list.d/nodesource.list
    
    # Install Node.js
    sudo apt update
    sudo apt install nodejs -y
    
    # Verify installation
    node --version
    npm --version
    
    log_success "Node.js installed"
}

install_caddy() {
    if [[ "$SKIP_CADDY_INSTALL" == "yes" ]]; then
        log_info "Skipping Caddy installation (SKIP_CADDY_INSTALL=yes)"
        return
    fi
    
    log_section "Installing Caddy Reverse Proxy"
    
    # Check if Caddy is already installed
    if command -v caddy &> /dev/null; then
        log_info "Caddy already installed"
        return
    fi
    
    # Add Caddy repository
    sudo apt install -y debian-keyring debian-archive-keyring apt-transport-https
    curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | sudo gpg --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
    curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' | sudo tee /etc/apt/sources.list.d/caddy-stable.list
    
    # Install Caddy
    sudo apt update
    sudo apt install caddy -y
    
    log_success "Caddy installed"
}

install_utilities() {
    if [[ "$INSTALL_UTILITIES" != "yes" ]]; then
        log_info "Skipping utilities installation (INSTALL_UTILITIES != yes)"
        return
    fi
    
    log_section "Installing Utilities"
    
    sudo apt install unzip nano ncdu zip -y
    
    log_success "Utilities installed"
}

install_pm2() {
    if [[ "$SKIP_PM2_INSTALL" == "yes" ]]; then
        log_info "Skipping PM2 installation (SKIP_PM2_INSTALL=yes)"
        return
    fi
    
    log_section "Installing PM2 Process Manager"
    
    # Check if PM2 is already installed
    if command -v pm2 &> /dev/null; then
        log_info "PM2 already installed"
        return
    fi
    
    sudo npm install pm2 -g
    
    log_success "PM2 installed"
}

download_foundry() {
    log_section "Downloading Foundry VTT"
    
    # Create installation directory
    sudo -u "$FOUNDRY_USER" mkdir -p "$FOUNDRY_INSTALL_DIR"
    
    # Download Foundry
    log_info "Downloading Foundry from URL..."
    sudo -u "$FOUNDRY_USER" wget --output-document "${FOUNDRY_INSTALL_DIR}/foundryvtt.zip" "$FOUNDRY_DOWNLOAD_URL"
    
    # Extract
    log_info "Extracting Foundry..."
    sudo -u "$FOUNDRY_USER" unzip "${FOUNDRY_INSTALL_DIR}/foundryvtt.zip" -d "$FOUNDRY_INSTALL_DIR/"
    
    # Cleanup
    sudo -u "$FOUNDRY_USER" rm "${FOUNDRY_INSTALL_DIR}/foundryvtt.zip"
    
    log_success "Foundry downloaded and extracted"
}

create_data_directory() {
    log_section "Creating Foundry Data Directory"
    
    sudo -u "$FOUNDRY_USER" mkdir -p "$FOUNDRY_DATA_DIR"
    
    log_success "Data directory created: $FOUNDRY_DATA_DIR"
}

test_foundry() {
    log_section "Testing Foundry Installation"
    
    log_info "Starting Foundry for initial test..."
    log_warning "This will run for 10 seconds then automatically stop"
    
    # Determine the correct path to main.js
    if [[ -f "${FOUNDRY_INSTALL_DIR}/main.js" ]]; then
        MAIN_JS_PATH="${FOUNDRY_INSTALL_DIR}/main.js"
    elif [[ -f "${FOUNDRY_INSTALL_DIR}/resources/app/main.js" ]]; then
        MAIN_JS_PATH="${FOUNDRY_INSTALL_DIR}/resources/app/main.js"
    else
        log_error "Cannot find main.js in Foundry installation"
        exit 1
    fi
    
    log_info "Using main.js at: $MAIN_JS_PATH"
    
    # Start Foundry in background and capture PID
    sudo -u "$FOUNDRY_USER" node "$MAIN_JS_PATH" --dataPath="$FOUNDRY_DATA_DIR" &
    FOUNDRY_PID=$!
    
    sleep 10
    
    # Kill the test process
    kill $FOUNDRY_PID 2>/dev/null || true
    wait $FOUNDRY_PID 2>/dev/null || true
    
    log_success "Foundry test complete"
}

setup_pm2() {
    log_section "Setting Up PM2 to Manage Foundry"
    
    # Determine the correct path to main.js
    if [[ -f "${FOUNDRY_INSTALL_DIR}/main.js" ]]; then
        MAIN_JS_PATH="${FOUNDRY_INSTALL_DIR}/main.js"
    elif [[ -f "${FOUNDRY_INSTALL_DIR}/resources/app/main.js" ]]; then
        MAIN_JS_PATH="${FOUNDRY_INSTALL_DIR}/resources/app/main.js"
    else
        log_error "Cannot find main.js in Foundry installation"
        exit 1
    fi
    
    # Start Foundry with PM2 as the foundry user
    log_info "Starting Foundry with PM2..."
    sudo -u "$FOUNDRY_USER" pm2 start "node ${MAIN_JS_PATH} --dataPath=${FOUNDRY_DATA_DIR} --port=${FOUNDRY_PORT}" --name "$PM2_PROCESS_NAME"
    
    # Save PM2 configuration
    sudo -u "$FOUNDRY_USER" pm2 save
    
    # Setup PM2 startup
    log_info "Configuring PM2 to start on boot..."
    sudo -u "$FOUNDRY_USER" pm2 startup | grep "sudo" | bash
    
    # Verify PM2 status
    sudo -u "$FOUNDRY_USER" pm2 list
    
    log_success "PM2 configured to manage Foundry"
}

configure_caddy() {
    log_section "Configuring Caddy Reverse Proxy"
    
    # Create Caddyfile
    if [[ -n "$DOMAIN_NAME" ]]; then
        log_info "Configuring Caddy with domain: $DOMAIN_NAME"
        CADDY_CONFIG="# Foundry VTT Caddy Configuration

$DOMAIN_NAME {
    reverse_proxy localhost:${FOUNDRY_PORT}
    encode zstd gzip
}

https:// {
    tls internal {
        on_demand
    }
    reverse_proxy localhost:${FOUNDRY_PORT}
    encode zstd gzip
}
"
    else
        log_info "Configuring Caddy with self-signed certificate (no domain)"
        CADDY_CONFIG="# Foundry VTT Caddy Configuration (Self-Signed)

https:// {
    tls internal {
        on_demand
    }
    reverse_proxy localhost:${FOUNDRY_PORT}
    encode zstd gzip
}
"
    fi
    
    # Write Caddyfile
    echo "$CADDY_CONFIG" | sudo tee /etc/caddy/Caddyfile > /dev/null
    
    # Restart Caddy
    sudo service caddy restart
    
    log_success "Caddy configured and restarted"
}

configure_foundry_options() {
    log_section "Configuring Foundry Options"
    
    OPTIONS_FILE="${FOUNDRY_DATA_DIR}/Config/options.json"
    
    # Wait for options.json to be created
    if [[ ! -f "$OPTIONS_FILE" ]]; then
        log_info "Waiting for Foundry to create options.json..."
        sleep 5
    fi
    
    if [[ ! -f "$OPTIONS_FILE" ]]; then
        log_warning "options.json not found. You may need to configure it manually later."
        return
    fi
    
    # Backup original
    sudo -u "$FOUNDRY_USER" cp "$OPTIONS_FILE" "${OPTIONS_FILE}.backup"
    
    # Update options
    log_info "Updating proxySSL and proxyPort settings..."
    sudo -u "$FOUNDRY_USER" sed -i 's/"proxyPort": [0-9]*/"proxyPort": 443/' "$OPTIONS_FILE"
    sudo -u "$FOUNDRY_USER" sed -i 's/"proxySSL": false/"proxySSL": true/' "$OPTIONS_FILE"
    
    if [[ -n "$DOMAIN_NAME" ]]; then
        log_info "Setting hostname to: $DOMAIN_NAME"
        sudo -u "$FOUNDRY_USER" sed -i "s/\"hostname\": \"[^\"]*\"/\"hostname\": \"${DOMAIN_NAME}\"/" "$OPTIONS_FILE"
    fi
    
    # Restart Foundry
    sudo -u "$FOUNDRY_USER" pm2 restart "$PM2_PROCESS_NAME"
    
    log_success "Foundry options configured"
}

create_swapfile() {
    if [[ "$CREATE_SWAPFILE" != "yes" ]]; then
        log_info "Skipping swapfile creation (CREATE_SWAPFILE != yes)"
        return
    fi
    
    log_section "Creating Swapfile (${SWAPFILE_SIZE}GB)"
    
    # Check if swapfile already exists
    if [[ -f /swapfile ]]; then
        log_info "Swapfile already exists"
        sudo swapon --show
        return
    fi
    
    # Create swapfile
    sudo fallocate -l "${SWAPFILE_SIZE}G" /swapfile
    sudo chmod 600 /swapfile
    sudo mkswap /swapfile
    
    # Add to fstab if not already there
    if ! grep -q "/swapfile" /etc/fstab; then
        echo "/swapfile swap swap defaults 0 0" | sudo tee -a /etc/fstab
    fi
    
    # Enable swapfile
    sudo swapon -a
    
    # Verify
    sudo swapon --show
    
    log_success "Swapfile created and enabled"
}

display_completion_info() {
    log_section "Installation Complete!"
    
    echo -e "${GREEN}Foundry VTT has been successfully installed!${NC}"
    echo ""
    echo "Configuration Details:"
    echo "  - Foundry User: $FOUNDRY_USER"
    echo "  - Installation: $FOUNDRY_INSTALL_DIR"
    echo "  - Data Directory: $FOUNDRY_DATA_DIR"
    echo "  - Port: $FOUNDRY_PORT"
    echo ""
    
    if [[ -n "$DOMAIN_NAME" ]]; then
        echo "Access Foundry at: https://${DOMAIN_NAME}"
    else
        echo "Access Foundry at: https://<your-server-ip>"
        echo "Note: You will see a certificate warning (self-signed cert)"
    fi
    echo ""
    
    echo "Useful Commands:"
    echo "  - View Foundry logs: sudo -u $FOUNDRY_USER pm2 logs $PM2_PROCESS_NAME"
    echo "  - Restart Foundry: sudo -u $FOUNDRY_USER pm2 restart $PM2_PROCESS_NAME"
    echo "  - Stop Foundry: sudo -u $FOUNDRY_USER pm2 stop $PM2_PROCESS_NAME"
    echo "  - Start Foundry: sudo -u $FOUNDRY_USER pm2 start $PM2_PROCESS_NAME"
    echo "  - PM2 status: sudo -u $FOUNDRY_USER pm2 list"
    echo ""
    
    if [[ "$CREATE_SWAPFILE" == "yes" ]]; then
        echo "Swapfile: ${SWAPFILE_SIZE}GB swapfile created"
    fi
    
    echo ""
    echo -e "${YELLOW}Next Steps:${NC}"
    echo "  1. Open Foundry in your browser"
    echo "  2. Enter your license key"
    echo "  3. Create an admin password"
    echo "  4. Start gaming!"
    echo ""
}

################################################################################
# Main Execution
################################################################################

main() {
    log_section "Foundry VTT Automated Setup"
    
    # Pre-flight checks
    check_root
    check_sudo
    load_config
    validate_config
    
    # Confirm before proceeding
    echo ""
    read -p "Ready to begin installation? (y/n): " -n 1 -r
    echo ""
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        log_warning "Installation cancelled by user"
        exit 0
    fi
    
    # Execute installation steps
    create_user
    update_system
    install_nodejs
    install_caddy
    install_utilities
    install_pm2
    create_swapfile
    download_foundry
    create_data_directory
    test_foundry
    setup_pm2
    configure_caddy
    configure_foundry_options
    
    # Display completion info
    display_completion_info
}

# Run main function
main "$@"
