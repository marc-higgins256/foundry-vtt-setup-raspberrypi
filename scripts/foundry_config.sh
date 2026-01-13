#!/bin/bash
# Foundry VTT Configuration File
# Edit the values below to customize your installation
# Leave optional variables empty (="") to skip those sections

# ===== REQUIRED SETTINGS =====

# The non-root user that will run Foundry (default: foundry)
FOUNDRY_USER="foundry"

# Password for the new user (leave empty if user already exists)
FOUNDRY_USER_PASSWORD=""

# Your Foundry VTT download URL (get from foundryvtt.com - timed URL for NodeJS version)
# REQUIRED: Get this from your Foundry account -> Purchased Licenses -> NodeJS -> Timed URL
FOUNDRY_DOWNLOAD_URL=""

# Your domain name (e.g., foundry.example.com)
# Leave empty if you don't have a domain (will use self-signed cert)
DOMAIN_NAME=""

# ===== OPTIONAL SETTINGS =====

# Create swapfile? (recommended for 2GB RAM systems)
# Set to "yes" to enable, empty or "no" to skip
CREATE_SWAPFILE="yes"

# Swapfile size in GB (default: 2)
SWAPFILE_SIZE="2"

# Custom installation directory (default: ~/foundry)
FOUNDRY_INSTALL_DIR=""

# Custom userdata directory (default: ~/foundryuserdata)
FOUNDRY_DATA_DIR=""

# Custom port for Foundry (default: 30000)
FOUNDRY_PORT="30000"

# PM2 process name (default: foundry)
PM2_PROCESS_NAME="foundry"

# Node.js version to install (default: 22)
NODEJS_VERSION="22"

# ===== ADVANCED SETTINGS =====

# Skip user creation (set to "yes" if user already exists)
SKIP_USER_CREATION="no"

# Skip system update (set to "yes" to skip apt update/upgrade)
SKIP_SYSTEM_UPDATE="no"

# Skip Node.js installation (set to "yes" if already installed)
SKIP_NODEJS_INSTALL="no"

# Skip Caddy installation (set to "yes" if already installed)
SKIP_CADDY_INSTALL="no"

# Skip PM2 installation (set to "yes" if already installed)
SKIP_PM2_INSTALL="no"

# Install additional utilities (ncdu, zip) - "yes" or "no"
INSTALL_UTILITIES="yes"

# ===== VALIDATION MESSAGES =====
# These are automatically set by the script - do not modify
CONFIG_LOADED="true"
