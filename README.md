# Foundry VTT Automated Setup for Raspberry Pi 5

This automated setup script installs and configures Foundry Virtual Tabletop on your Raspberry Pi 5 with a single command. Based on the official [Foundry VTT Linux Installation Guide](https://foundryvtt.wiki/en/setup/linux-installation).

## 📋 What This Script Does

- ✅ Creates a dedicated user for Foundry
- ✅ Installs Node.js v22
- ✅ Installs and configures Caddy reverse proxy (HTTPS)
- ✅ Installs PM2 process manager (auto-restart on boot)
- ✅ Downloads and extracts Foundry VTT
- ✅ Configures Foundry with proper settings
- ✅ Sets up automatic startup on reboot
- ✅ Optionally creates a swapfile (recommended for 2GB RAM)
- ✅ Optionally configures a custom domain name

## 📦 Project Structure

```
foundry-vtt-setup-raspberrypi/
├── README.md                    # This file
└── scripts/
    ├── foundry_config.sh        # Configuration file (edit this)
    └── foundry_setup.sh         # Main installation script
```

## 🔧 Prerequisites

### On Your Raspberry Pi 5
- 64-bit Raspberry Pi OS installed
- At least 2GB RAM (4GB recommended)
- Internet connection
- SSH access enabled
- A user with sudo privileges

### Before You Start
- A valid Foundry VTT license
- Your Foundry download URL (get from your account)
- (Optional) A domain name pointing to your Pi's IP

## 📥 Step 1: Transfer Files to Your Raspberry Pi

### Option A: Using SCP from Windows PowerShell

```powershell
# Navigate to the project directory
cd path\to\foundry-vtt-setup-raspberrypi

# Replace <raspberry-pi-ip> with your Pi's IP address (e.g., 192.168.1.100)
scp scripts\foundry_config.sh pi@<raspberry-pi-ip>:~/
scp scripts\foundry_setup.sh pi@<raspberry-pi-ip>:~/
```

### Option B: Using WinSCP or FileZilla (GUI)

1. Download [WinSCP](https://winscp.net/) or [FileZilla](https://filezilla-project.org/)
2. Connect to your Pi via SFTP:
   - Host: Your Pi's IP address
   - Username: `pi` (or your user)
   - Port: 22
3. Navigate to your home directory on the Pi
4. Transfer the files from `foundry-vtt-setup-raspberrypi/scripts/` folder:
   - Drag and drop `foundry_config.sh`
   - Drag and drop `foundry_setup.sh`

### Option C: Manual Copy-Paste

```bash
# SSH into your Pi
ssh pi@<raspberry-pi-ip>

# Create the files manually
nano ~/foundry_config.sh
# (Paste the config file content from scripts/foundry_config.sh, then Ctrl+X, Y, Enter to save)

nano ~/foundry_setup.sh
# (Paste the script content from scripts/foundry_setup.sh, then Ctrl+X, Y, Enter to save)
```

## ⚙️ Step 2: Configure Your Settings

SSH into your Raspberry Pi:

```bash
ssh pi@<raspberry-pi-ip>
```

Edit the configuration file:

```bash
nano ~/foundry_config.sh
```

### Required Settings

**FOUNDRY_DOWNLOAD_URL** (Required)
1. Go to https://foundryvtt.com/me/licenses
2. Select the **Node.js** version
3. Click the **🔗 Timed URL** button (NOT the Download button)
4. Paste the URL into the config file between the quotes

Example:
```bash
FOUNDRY_DOWNLOAD_URL="https://foundryvtt.s3.amazonaws.com/releases/12.331/..."
```

**FOUNDRY_USER** (Required)
- Default: `foundry`
- This user will run Foundry VTT
- Leave default unless you have a specific reason to change

**FOUNDRY_USER_PASSWORD** (Optional)
- Leave empty if the user already exists
- Set a password if creating a new user
- You can also leave empty to be prompted during installation

### Optional Settings

**DOMAIN_NAME**
- Your domain name (e.g., `foundry.example.com`)
- Leave empty if you don't have a domain (will use self-signed certificate)
- Example: `DOMAIN_NAME="foundry.mydomain.com"`

**CREATE_SWAPFILE**
- Set to `"yes"` to create a swapfile (recommended for 2GB RAM)
- Set to `"no"` or `""` to skip

**SWAPFILE_SIZE**
- Size in GB (default: `"2"`)
- Only used if CREATE_SWAPFILE is enabled

**Custom Directories** (Advanced)
- Leave empty to use defaults
- `FOUNDRY_INSTALL_DIR` - Where Foundry is installed
  - Default: `/home/foundry/foundry`
  - Example: `FOUNDRY_INSTALL_DIR="/home/foundry/foundry-v12"`
  - Example: `FOUNDRY_INSTALL_DIR="/opt/foundry"`
- `FOUNDRY_DATA_DIR` - Where your worlds/assets are stored
  - Default: `/home/foundry/foundryuserdata`
  - Example: `FOUNDRY_DATA_DIR="/home/foundry/foundry-data"`
  - Example: `FOUNDRY_DATA_DIR="/mnt/external/foundry-userdata"`

**Skip Options** (Advanced)
- Set any to `"yes"` to skip that step
- Useful if you've already installed some components

Save and exit: Press `Ctrl+X`, then `Y`, then `Enter`

## 🚀 Step 3: Run the Installation

Make the script executable:

```bash
chmod +x ~/foundry_setup.sh
```

Run the installation:

```bash
./foundry_setup.sh
```

The script will:
1. Validate your configuration
2. Show you a summary
3. Ask for confirmation before proceeding
4. Install and configure everything automatically

**Estimated time:** 10-20 minutes (depending on internet speed)

## 🎮 Step 4: Access Foundry VTT

Once installation is complete:

### With a Domain Name
```
https://your-domain-name.com
```

### Without a Domain Name (Self-Signed Certificate)
```
https://<your-raspberry-pi-ip>
```
- You'll see a security warning (this is normal with self-signed certs)
- Click "Advanced" → "Proceed to site"

### First Time Setup
1. Enter your Foundry VTT license key
2. Create an admin password
3. Start creating your worlds!

## 🛠️ Useful Commands

After installation, you can manage Foundry with these commands:

```bash
# View Foundry logs
sudo -u foundry pm2 logs foundry

# Restart Foundry
sudo -u foundry pm2 restart foundry

# Stop Foundry
sudo -u foundry pm2 stop foundry

# Start Foundry
sudo -u foundry pm2 start foundry

# Check Foundry status
sudo -u foundry pm2 list

# View swapfile status
sudo swapon --show
```

## 🔍 Troubleshooting

### Port Forwarding (Home Network)
If hosting on your home network, you need to forward these ports on your router:
- Port `80` (TCP) - HTTP
- Port `443` (TCP + UDP) - HTTPS

Refer to your router's documentation for port forwarding instructions.

### Firewall Issues
If you can't connect, check if UFW is blocking ports:

```bash
sudo ufw status
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw allow 443/udp
```

### DNS Not Resolving
If your domain doesn't work immediately:
- DNS changes can take 5 minutes to 2 hours to propagate
- Test from an external device (not on your local network)
- Verify your domain's A record points to your public IP

### View Script Logs
The script outputs detailed logs. If something fails:
- Read the error messages carefully
- Check that all required settings are configured
- Ensure your Pi has internet access
- Verify you have sudo privileges

### Getting Help
- Official Foundry Discord: https://discord.gg/foundryvtt
- Channel: `#install-and-connection`
- Include which step failed and any error messages

## 🔄 Updating Foundry

To update to a new version of Foundry:

1. Stop Foundry: `sudo -u foundry pm2 stop foundry`
2. Backup your current installation: `mv ~/foundry ~/foundry-backup`
3. Get a new download URL from your Foundry account
4. Update `FOUNDRY_DOWNLOAD_URL` in `foundry_config.sh`
5. Run the script again: `./foundry_setup.sh`

Your userdata (worlds, assets, modules) will not be affected.

## 📁 Directory Structure

### On Your Windows PC
```
foundry-vtt-setup-raspberrypi/
├── README.md                    # Documentation
└── scripts/
    ├── foundry_config.sh        # Your configuration settings
    └── foundry_setup.sh         # Installation script
```

### On Your Raspberry Pi (After Installation)
```
/home/foundry/
├── foundry/              # Foundry VTT installation
│   ├── main.js          # Main application file
│   └── resources/       # Application resources
└── foundryuserdata/     # Your data (worlds, assets, etc.)
    ├── Config/          # Configuration files
    ├── Data/            # Worlds, actors, items, etc.
    └── Logs/            # Application logs
```

## 🔐 Security Notes

- The script creates a dedicated user with limited privileges
- Caddy automatically handles SSL certificates
- Self-signed certificates are secure but show browser warnings
- Use a real domain for the best experience
- Keep your Pi's OS updated: `sudo apt update && sudo apt upgrade`

## 📝 Configuration Reference

### Minimal Configuration (Required)
```bash
FOUNDRY_USER="foundry"
FOUNDRY_DOWNLOAD_URL="<your-timed-url-here>"
```

### Recommended Configuration
```bash
FOUNDRY_USER="foundry"
FOUNDRY_DOWNLOAD_URL="<your-timed-url-here>"
DOMAIN_NAME="foundry.yourdomain.com"
CREATE_SWAPFILE="yes"
SWAPFILE_SIZE="2"
```

### Advanced Configuration
```bash
FOUNDRY_USER="foundry"
FOUNDRY_DOWNLOAD_URL="<your-timed-url-here>"
DOMAIN_NAME="foundry.yourdomain.com"
CREATE_SWAPFILE="yes"
SWAPFILE_SIZE="2"
FOUNDRY_PORT="30000"
PM2_PROCESS_NAME="foundry"
NODEJS_VERSION="22"
INSTALL_UTILITIES="yes"
```

## 🤝 Contributing

Found an issue or have a suggestion? This script is based on the official Foundry VTT community wiki guide. For script issues, please provide:
- Your Raspberry Pi model and OS version
- The exact error message
- The step where it failed

## 📜 License

This script is provided as-is for Foundry VTT users. The script automates the installation process described in the [official Foundry VTT Community Wiki](https://foundryvtt.wiki/en/setup/linux-installation).

Foundry VTT itself is a licensed product. You must own a valid Foundry VTT license to use this script.

## 🎯 Quick Start Checklist

- [ ] Raspberry Pi 5 with 64-bit Raspberry Pi OS installed
- [ ] SSH access configured
- [ ] Valid Foundry VTT license
- [ ] (Optional) Domain name configured with A record
- [ ] Files transferred to Raspberry Pi
- [ ] `foundry_config.sh` edited with your settings
- [ ] Script made executable (`chmod +x`)
- [ ] Script executed successfully
- [ ] Foundry accessible via browser
- [ ] License key entered
- [ ] Admin password created
- [ ] **Ready to play!** 🎲

---

**Roll Initiative! 🎲🗡️🐉**
