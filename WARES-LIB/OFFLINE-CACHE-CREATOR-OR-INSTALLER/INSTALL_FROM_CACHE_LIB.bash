#!/bin/bash

# ==================================================================================================
#
#                    Offline Cache Installer & Full-Send Deployer
#
# This script provides a comprehensive interface for installing software configurations
# from a pre-created offline cache. It supports full-send deployment as well as modular
# installation of individual options:
#   - Option 3:  Manually installed Wares Only [.DEB Files]
#   - UBUNTU_GNOME_VANILLA: Wares for Ubuntu Vanilla [GNOME DE]
#   - Option 7:  COPY GNOME PANEL SETTINGS & APP CONFIGS TO /ETC/SKEL
#   - Option 13: Install custom shell scripts to /bin & set permissions (chmod 777)
#   - Option 14: Install WARES-INCLUDED to $HOME and to /etc/skel
#   - Option WOL: Wake On LAN Copy WOL Targets to /bin
#   - GAMING:    Emulators, Flatpaks, Cores & BIOS
#   - FULL_SEND: Complete installation of options UBUNTU_GNOME_VANILLA + 3 + 7 + 13 + 14 + WOL
#
# ==================================================================================================

# --- SCRIPT INITIALIZATION ---

# Enforce root privileges.
if [ "$EUID" -ne 0 ]; then
	echo "This script needs to be run with root privileges. Re-running with sudo..."
	exec sudo "$0" "$@"
	exit 1
fi

# Check for essential commands required for the installer to function.
for cmd in whiptail dpkg apt 7z tar; do
	if ! command -v "$cmd" &>/dev/null; then
		echo "Warning: Required command '$cmd' is not installed."
		if [ -n "$CACHE_DIR" ] && [ -d "$CACHE_DIR/apt_packages_bundle" ]; then
			echo "Attempting to install missing tool '$cmd' from apt_packages_bundle..."
			dpkg -i "$CACHE_DIR/apt_packages_bundle/whiptail"*.deb 2>/dev/null || true
			dpkg -i "$CACHE_DIR/apt_packages_bundle/7zip"*.deb 2>/dev/null || true
			dpkg -i "$CACHE_DIR/apt_packages_bundle/p7zip"*.deb 2>/dev/null || true
			dpkg -i "$CACHE_DIR/apt_packages_bundle/tar"*.deb 2>/dev/null || true
		fi
	fi
done

# --- GLOBAL VARIABLES & HELPER FUNCTIONS ---

if [ -n "$SUDO_USER" ]; then
	TARGET_USER="$SUDO_USER"
else
	TARGET_USER="$(logname 2>/dev/null || echo "$USER")"
fi
TARGET_HOME=$(getent passwd "$TARGET_USER" | cut -d: -f6)
CD_DIRNAME=$(dirname "$(realpath "$0")")

declare -A COLORS=(
	[RESET]="\033[0m"
	[BOLD]="\033[1m"
	[GREEN]="\033[32m"
	[YELLOW]="\033[93m"
	[CYAN]="\033[96m"
	[RED]="\033[31m"
)

FUN_VERBOSE_INSTALLING_NO_APT_UPDATE() {
	echo "" >&2
	tput setab 7 >&2
	tput setaf 18 >&2
	echo "-_-_-_-_-_-_-_-_-_-_-_ Installing $1 _-_-_-_-_-_-_-_-_-_-_-" >&2
	tput sgr0 >&2
}

FUN_CHOICE_BLOCK_INDICATOR() {
	echo "" >&2
	tput setab 112 >&2
	tput setaf 234 >&2
	tput bold >&2
	echo "_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_." >&2
	echo -e "\n-_-_-_-_-_-_-_-_-_-_-_ Installing $1 _-_-_-_-_-_-_-_-_-_-_- \n" >&2
	echo "_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_.-_." >&2
	tput sgr0 >&2
}

get_cache_dir() {
	if [ -n "$CACHE_DIR" ] && [ -d "$CACHE_DIR" ]; then
		return 0
	fi

	local default_dir=""
	if [ -f "$CD_DIRNAME/../../AUTO_INSTALLS_MASTER.bash" ]; then
		default_dir="$(realpath "$CD_DIRNAME/../..")/APT_OFFLINE_CACHE"
	else
		default_dir="$(realpath "$CD_DIRNAME/../../..")/APT_OFFLINE_CACHE"
	fi

	CACHE_DIR=$(whiptail --inputbox "Enter the absolute path of the offline cache directory:" 10 78 "$default_dir" --title "Cache Location" 3>&1 1>&2 2>&3)
	if [ -z "$CACHE_DIR" ] || [ ! -d "$CACHE_DIR" ]; then
		whiptail --title "Error" --msgbox "Operation cancelled or cache directory not found. Please ensure the path is correct." 8 78
		exit 0
	fi
}

# SECTION - 1. Option 3: Manually installed Wares [.DEB Files Only]
FUN_INSTALL_MANUAL_WARES_FROM_CACHE() {
	FUN_CHOICE_BLOCK_INDICATOR "Option 3: Manually Installed Wares [.DEB Files] from Cache"

	local MANUAL_WARES_DIR="$CACHE_DIR/local_files_bundle/manual_install_wares"
	if [ ! -d "$MANUAL_WARES_DIR" ]; then
		MANUAL_WARES_DIR="$CACHE_DIR/manual_install_wares"
	fi

	if [ ! -d "$MANUAL_WARES_DIR" ]; then
		echo "Warning: manual_install_wares directory not found in cache ($MANUAL_WARES_DIR)."
		return 1
	fi

	# Determine Ubuntu release version
	local __RELEASE_VERSION
	__RELEASE_VERSION=$(cat /etc/lsb-release 2>/dev/null | grep -o "DISTRIB_RELEASE=[0-9][0-9].[0-9][0-9]" | sed 's/DISTRIB_RELEASE=//' | tr -d '[:space:]')
	local UBUNTU_VERSION_CHOICE=1
	if [[ "$__RELEASE_VERSION" == "24.04" ]]; then
		UBUNTU_VERSION_CHOICE=2
	elif [[ "$__RELEASE_VERSION" == "26.04" ]]; then
		UBUNTU_VERSION_CHOICE=1
	fi

	local DEB_DIR="$MANUAL_WARES_DIR/DEB-FILES/UBUNTU_VERSION_CHOICE_${UBUNTU_VERSION_CHOICE}"
	if [ -d "$DEB_DIR" ]; then
		echo "--> Installing manual .deb files for Ubuntu release $__RELEASE_VERSION (Choice $UBUNTU_VERSION_CHOICE)..."
		sudo dpkg -i --force-depends "$DEB_DIR"/*.deb 2>/dev/null || true
	fi

	# Also install any standalone root .deb files in manual_install_wares (e.g., linux-wifi-hotspot)
	for deb_file in "$MANUAL_WARES_DIR"/*.deb; do
		if [ -f "$deb_file" ]; then
			echo "--> Installing $deb_file..."
			sudo dpkg -i --force-depends "$deb_file" 2>/dev/null || true
		fi
	done

	sudo apt-get -f install -y
	echo "✔ Option 3: Manual wares installed successfully."
}

# SECTION - 2. Option 7: GNOME Panel Settings & App Configs to /etc/skel
FUN_INSTALL_GNOME_PANEL_CONFIGS_FROM_CACHE() {
	FUN_CHOICE_BLOCK_INDICATOR "Option 7: GNOME Panel Settings & App Configs to /etc/skel from Cache"

	local THEMES_DIR="$CACHE_DIR/local_files_bundle/themes_and_configs"
	if [ ! -d "$THEMES_DIR" ]; then THEMES_DIR="$CACHE_DIR/themes_and_configs"; fi

	local WORKER_TEMP
	WORKER_TEMP=$(mktemp -d)
	chmod -R 777 "$WORKER_TEMP"

	local PANEL_ARCHIVE
	PANEL_ARCHIVE=$(find "$THEMES_DIR" -name "*panel-settings-theme-configs.7z" 2>/dev/null | head -n1)
	if [ -z "$PANEL_ARCHIVE" ]; then
		PANEL_ARCHIVE=$(find "$THEMES_DIR" -name "*.7z" 2>/dev/null | head -n1)
	fi

	if [ -n "$PANEL_ARCHIVE" ] && [ -f "$PANEL_ARCHIVE" ]; then
		echo "--> Extracting $PANEL_ARCHIVE..."
		7z x "$PANEL_ARCHIVE" -o"$WORKER_TEMP" -y

		# Deploy Templates to /etc/skel and $TARGET_HOME
		if [ -d "$WORKER_TEMP/Templates" ]; then
			echo "--> Deploying Templates..."
			sudo cp -rf "$WORKER_TEMP/Templates" /etc/skel/
			sudo cp -rf "$WORKER_TEMP/Templates" "$TARGET_HOME/"
		fi

		# Deploy dconf configuration
		sudo mkdir -p /etc/skel/.config/dconf/ "$TARGET_HOME/.config/dconf/"
		if [ -f "$WORKER_TEMP/user" ]; then
			echo "--> Deploying dconf user file..."
			sudo cp -rf "$WORKER_TEMP/user" /etc/skel/.config/dconf/
			local SRC_SUM
			SRC_SUM=$(md5sum "$WORKER_TEMP/user" | awk '{print $1}' | tr -d '[:space:]')
			for i in {1..4}; do
				sudo cp -rf "$WORKER_TEMP/user" "$TARGET_HOME/.config/dconf/user"
				if [ -s "$TARGET_HOME/.config/dconf/user" ]; then
					local DEST_SUM
					DEST_SUM=$(md5sum "$TARGET_HOME/.config/dconf/user" | awk '{print $1}' | tr -d '[:space:]')
					if [ "$SRC_SUM" = "$DEST_SUM" ]; then
						echo "Verified: user file copied to $TARGET_HOME/.config/dconf/user (attempt $i, checksum match)"
						break
					fi
				fi
				sleep 0.5
			done
		fi

		# Load dconf text dump if available
		if [ -f "$WORKER_TEMP/my-dconf-settings.txt" ]; then
			echo "--> Loading dconf settings dump into active session..."
			sudo -u "$TARGET_USER" dconf load / < "$WORKER_TEMP/my-dconf-settings.txt" 2>/dev/null || true
		fi

		# Deploy .bashrc
		if [ -f "$WORKER_TEMP/kawaii-parrot.bashrc" ]; then
			echo "--> Deploying kawaii-parrot .bashrc to /etc/skel, /root, and $TARGET_HOME..."
			sudo cp -rf "$WORKER_TEMP/kawaii-parrot.bashrc" /etc/skel/.bashrc
			sudo cp -rf "$WORKER_TEMP/kawaii-parrot.bashrc" /root/.bashrc
			sudo cp -rf "$WORKER_TEMP/kawaii-parrot.bashrc" "$TARGET_HOME/.bashrc"
		elif [ -f "$THEMES_DIR/parrot.bashrc" ]; then
			sudo cp -rf "$THEMES_DIR/parrot.bashrc" /etc/skel/.bashrc
			sudo cp -rf "$THEMES_DIR/parrot.bashrc" /root/.bashrc
			sudo cp -rf "$THEMES_DIR/parrot.bashrc" "$TARGET_HOME/.bashrc"
		fi
	fi

	# Set default MIME applications
	echo "--> Setting default applications (~/.config/mimeapps.list & /etc/skel)..."
	cat <<-EOF | sudo tee "$TARGET_HOME/.config/mimeapps.list" >/dev/null
[Default Applications]
text/html=google-chrome.desktop
x-scheme-handler/http=google-chrome.desktop
x-scheme-handler/https=google-chrome.desktop
x-scheme-handler/about=google-chrome.desktop
x-scheme-handler/unknown=google-chrome.desktop
application/json=org.gnome.TextEditor.desktop
application/x-7z-compressed=org.gnome.FileRoller.desktop
application/vnd.rar=org.gnome.FileRoller.desktop
application/zip=org.gnome.FileRoller.desktop
application/x-tar=org.gnome.FileRoller.desktop
application/gzip=org.gnome.FileRoller.desktop
application/x-bzip2=org.gnome.FileRoller.desktop
application/x-xz=org.gnome.FileRoller.desktop
application/x-rar=org.gnome.FileRoller.desktop
application/x-compress=org.gnome.FileRoller.desktop
application/x-compressed-tar=org.gnome.FileRoller.desktop
video/mp4=vlc.desktop
video/webm=vlc.desktop
video/x-matroska=vlc.desktop
audio/mp4=vlc.desktop

[Added Associations]
application/json=org.gnome.TextEditor.desktop;
application/x-7z-compressed=org.gnome.FileRoller.desktop;
application/vnd.rar=org.gnome.FileRoller.desktop;
application/zip=org.gnome.FileRoller.desktop;
application/x-tar=org.gnome.FileRoller.desktop;
application/gzip=org.gnome.FileRoller.desktop;
application/x-bzip2=org.gnome.FileRoller.desktop;
application/x-xz=org.gnome.FileRoller.desktop;
application/x-rar=org.gnome.FileRoller.desktop;
application/x-compress=org.gnome.FileRoller.desktop;
application/x-compressed-tar=org.gnome.FileRoller.desktop;
video/mp4=vlc.desktop;
video/webm=vlc.desktop;
video/x-matroska=vlc.desktop;
audio/mp4=vlc.desktop;
EOF
	sudo chmod 777 "$TARGET_HOME/.config/mimeapps.list"
	sudo mkdir -p /etc/skel/.config/
	sudo cp -rf "$TARGET_HOME/.config/mimeapps.list" /etc/skel/.config/
	sudo chmod 777 /etc/skel/.config/mimeapps.list

	# System power & lid configuration
	echo "--> Configuring lid-close actions in /etc/systemd/logind.conf..."
	sudo sed -i s/^HandleLidSwitch=ignore//g /etc/systemd/logind.conf
	sudo sed -i s/^HandleLidSwitchExternalPower=ignore//g /etc/systemd/logind.conf
	echo "HandleLidSwitch=ignore" | sudo tee -a /etc/systemd/logind.conf >/dev/null
	echo "HandleLidSwitchExternalPower=ignore" | sudo tee -a /etc/systemd/logind.conf >/dev/null

	sudo -u "$TARGET_USER" gsettings set org.gnome.settings-daemon.plugins.power lid-close-suspend-with-external-monitor false 2>/dev/null || true
	sudo -u "$TARGET_USER" gsettings set org.gnome.settings-daemon.plugins.power lid-close-ac-action 'nothing' 2>/dev/null || true

	# Disable automatic background updates
	echo "--> Disabling automatic APT background updates..."
	sudo sed -i 's/APT::Periodic::Update-Package-Lists "1";/APT::Periodic::Update-Package-Lists "0";/g' /etc/apt/apt.conf.d/20auto-upgrades 2>/dev/null || true
	sudo sed -i 's/APT::Periodic::Unattended-Upgrade "1";/APT::Periodic::Unattended-Upgrade "0";/g' /etc/apt/apt.conf.d/20auto-upgrades 2>/dev/null || true

	# Fix ownership in $TARGET_HOME
	sudo chown -R "$TARGET_USER:$TARGET_USER" "$TARGET_HOME/Templates" "$TARGET_HOME/.config" "$TARGET_HOME/.bashrc" 2>/dev/null || true

	# Safely disable sudo password asterisks
	echo 'Defaults !pwfeedback' >/tmp/check-sudo && \
		sudo chown root:root /tmp/check-sudo && \
		sudo chmod 440 /tmp/check-sudo && \
		sudo visudo -cf /tmp/check-sudo && \
		sudo mv /tmp/check-sudo /etc/sudoers.d/disable-asterisks && \
		sudo chown root:root /etc/sudoers.d/disable-asterisks && \
		sudo chmod 440 /etc/sudoers.d/disable-asterisks || true

	rm -rf "$WORKER_TEMP"
	echo "✔ Option 7: GNOME Panel Settings & App Configs deployed successfully."
}

# SECTION - 3. Option 13: Install custom shell scripts to /bin & set permissions (chmod 777)
FUN_INSTALL_CUSTOM_SCRIPTS_FROM_CACHE() {
	FUN_CHOICE_BLOCK_INDICATOR "Option 13: Installing Custom Shell Scripts to /bin (chmod 777)"

	local SCRIPTS_DIR="$CACHE_DIR/local_files_bundle/custom_scripts"
	if [ ! -d "$SCRIPTS_DIR" ]; then SCRIPTS_DIR="$CACHE_DIR/custom_scripts"; fi

	if [ ! -d "$SCRIPTS_DIR" ]; then
		echo "Warning: custom_scripts directory not found in cache ($SCRIPTS_DIR)."
		return 1
	fi

	sudo rm -rf /bin/CUSTOM-SH-SCRIPTS 2>/dev/null
	sudo mkdir -p /bin/CUSTOM-SH-SCRIPTS
	sudo cp -rf "$SCRIPTS_DIR"/. /bin/CUSTOM-SH-SCRIPTS/
	sudo chmod -R 777 /bin/CUSTOM-SH-SCRIPTS

	# Copy scripts directly to /bin for ease of execution
	sudo cp -rf "$SCRIPTS_DIR"/* /bin/ 2>/dev/null || true
	sudo chmod -R 777 /bin/custom-* 2>/dev/null || true

	# Add /bin/CUSTOM-SH-SCRIPTS to /etc/profile with PATH deduplication
	local PROFILE_FILE="/etc/profile"
	local dir="/bin/CUSTOM-SH-SCRIPTS"
	local PATH_BASE
	PATH_BASE=$(echo -n "$PATH" | awk -v RS=: '$0 != "" && !a[$0]++ {printf "%s%s", (i++ ? ":" : ""), $0}')
	local LINE="export PATH=$PATH_BASE:$dir"
	if ! grep -qsF "$LINE" "$PROFILE_FILE"; then
		echo "$LINE" | sudo tee -a "$PROFILE_FILE" >/dev/null
	fi
	case ":${PATH}:" in
		*":$dir:"*) ;;
		*) export PATH="$PATH:$dir" ;;
	esac

	echo "✔ Option 13: Custom shell scripts installed to /bin and /bin/CUSTOM-SH-SCRIPTS (chmod 777)."
}

# SECTION - 4. Option 14: Install WARES-INCLUDED to $HOME and to /etc/skel
FUN_INSTALL_WARES_INCLUDED_FROM_CACHE() {
	FUN_CHOICE_BLOCK_INDICATOR "Option 14: Installing WARES-INCLUDED to \$HOME and /etc/skel"

	local DOCS_DIR="$CACHE_DIR/local_files_bundle/supplementary_docs"
	if [ ! -d "$DOCS_DIR" ]; then DOCS_DIR="$CACHE_DIR/supplementary_docs"; fi
	if [ ! -d "$DOCS_DIR" ]; then DOCS_DIR="$CACHE_DIR/local_files_bundle/wares_included"; fi

	if [ ! -d "$DOCS_DIR" ]; then
		echo "Warning: supplementary_docs (WARES-INCLUDED) directory not found in cache ($DOCS_DIR)."
		return 1
	fi

	sudo rm -rf /etc/skel/WARES-INCLUDED "$TARGET_HOME/WARES-INCLUDED" 2>/dev/null
	sudo mkdir -p /etc/skel/WARES-INCLUDED "$TARGET_HOME/WARES-INCLUDED"
	sudo cp -rf "$DOCS_DIR"/. /etc/skel/WARES-INCLUDED/
	sudo cp -rf "$DOCS_DIR"/. "$TARGET_HOME/WARES-INCLUDED/"
	sudo chmod -R 777 "$TARGET_HOME/WARES-INCLUDED" /etc/skel/WARES-INCLUDED
	sudo chown -R "$TARGET_USER:$TARGET_USER" "$TARGET_HOME/WARES-INCLUDED" 2>/dev/null || true

	echo "✔ Option 14: WARES-INCLUDED installed to \$HOME and /etc/skel (chmod 777)."
}

# SECTION - 5. Option WOL: Wake On LAN Targets to /bin
FUN_INSTALL_WOL_FROM_CACHE() {
	FUN_CHOICE_BLOCK_INDICATOR "Option WOL: Installing Wake On LAN Targets to /bin"

	local WOL_DIR="$CACHE_DIR/local_files_bundle/wake_on_lan_targets"
	if [ ! -d "$WOL_DIR" ]; then WOL_DIR="$CACHE_DIR/wake_on_lan_targets"; fi

	if [ ! -d "$WOL_DIR" ]; then
		echo "Warning: wake_on_lan_targets directory not found in cache ($WOL_DIR)."
		return 1
	fi

	sudo rm -rf /bin/CUSTOM-WAKE-ON-LAN-TARGETS 2>/dev/null
	sudo mkdir -p /bin/CUSTOM-WAKE-ON-LAN-TARGETS
	sudo cp -rf "$WOL_DIR"/. /bin/CUSTOM-WAKE-ON-LAN-TARGETS/
	sudo chmod -R 777 /bin/CUSTOM-WAKE-ON-LAN-TARGETS/

	echo "✔ Option WOL: Wake On LAN targets copied to /bin/CUSTOM-WAKE-ON-LAN-TARGETS/ (chmod 777)."
}

# SECTION - 6. Core APT Packages Installation from Cache
FUN_INSTALL_APT_PACKAGES_FROM_CACHE() {
	FUN_CHOICE_BLOCK_INDICATOR "Installing Cached APT Packages"

	# Pre-seed debconf selections
	echo refind refind/install_to_esp boolean false | sudo debconf-set-selections
	echo macchanger macchanger/automatically_run boolean false | sudo debconf-set-selections
	echo "ttf-mscorefonts-installer msttcorefonts/accepted-mscorefonts-eula select true" | sudo debconf-set-selections
	echo virtualbox-ext-pack virtualbox-ext-pack/license select true | sudo debconf-set-selections

	if [ -d "$CACHE_DIR/apt_packages_bundle" ]; then
		local deb_count
		deb_count=$(find "$CACHE_DIR/apt_packages_bundle" -maxdepth 1 -name "*.deb" 2>/dev/null | wc -l)
		if [ "$deb_count" -gt 0 ]; then
			echo "--> Installing $deb_count debian packages from apt_packages_bundle..."
			find "$CACHE_DIR/apt_packages_bundle" -maxdepth 1 -name "*.deb" -exec sudo dpkg -i --force-depends {} + 2>/dev/null || true
		else
			echo "Note: No .deb files found in $CACHE_DIR/apt_packages_bundle."
		fi
	fi

	# Additional bundles containing .deb packages
	[ -d "$CACHE_DIR/other_sources_bundle/fastfetch" ] && sudo dpkg -i --force-depends "$CACHE_DIR/other_sources_bundle/fastfetch/"*.deb 2>/dev/null || true
	[ -d "$CACHE_DIR/other_sources_bundle/virtualbox" ] && sudo dpkg -i --force-depends "$CACHE_DIR/other_sources_bundle/virtualbox/"*.deb 2>/dev/null || true
	[ -d "$CACHE_DIR/other_sources_bundle/vscode" ] && sudo dpkg -i --force-depends "$CACHE_DIR/other_sources_bundle/vscode/"*.deb 2>/dev/null || true
	[ -d "$CACHE_DIR/other_sources_bundle/google_chrome" ] && sudo dpkg -i --force-depends "$CACHE_DIR/other_sources_bundle/google_chrome/"*.deb 2>/dev/null || true
	[ -d "$CACHE_DIR/gaming_bundle/dependencies/flatpak_installer_debs" ] && sudo dpkg -i --force-depends "$CACHE_DIR/gaming_bundle/dependencies/flatpak_installer_debs/"*.deb 2>/dev/null || true
	[ -d "$CACHE_DIR/gaming_bundle/dependencies/dolphin_build_deps" ] && sudo dpkg -i --force-depends "$CACHE_DIR/gaming_bundle/dependencies/dolphin_build_deps/"*.deb 2>/dev/null || true

	echo "--> Resolving dependencies and fixing broken packages..."
	sudo apt-get -f install -y
	echo "✔ APT packages installed from cache."
}

# SECTION - 7. Non-APT Tools & Binaries (Other Sources) Installation from Cache
FUN_INSTALL_OTHER_SOURCES_FROM_CACHE() {
	FUN_CHOICE_BLOCK_INDICATOR "Installing Tools & Binaries from Other Sources"

	local OTHER_SOURCES_DIR="$CACHE_DIR/other_sources_bundle"
	local WORKER_TEMP
	WORKER_TEMP=$(mktemp -d)
	chmod -R 777 "$WORKER_TEMP"

	# Charmbracelet Tools (gum, vhs)
	if [ -d "$OTHER_SOURCES_DIR/charmbracelets" ]; then
		echo "--> Installing Charmbracelet tools (gum, vhs)..."
		for archive in "$OTHER_SOURCES_DIR/charmbracelets/"*.tar.gz; do
			if [ -f "$archive" ]; then
				tar -xf "$archive" -C "$WORKER_TEMP" 2>/dev/null || true
				find "$WORKER_TEMP" -type f \( -name "gum" -o -name "vhs" \) -exec sudo cp -f {} /usr/local/bin/ \; 2>/dev/null || true
				sudo chmod 755 /usr/local/bin/gum /usr/local/bin/vhs 2>/dev/null || true
				rm -rf "$WORKER_TEMP"/*
			fi
		done
	fi

	# scrcpy
	local SCRCPY_ARCHIVE
	SCRCPY_ARCHIVE=$(find "$OTHER_SOURCES_DIR/scrcpy/" -name "scrcpy-linux-x86_64-*.tar.gz" 2>/dev/null | head -n1)
	if [ -f "$SCRCPY_ARCHIVE" ]; then
		echo "--> Installing scrcpy..."
		tar xf "$SCRCPY_ARCHIVE" -C "$WORKER_TEMP" 2>/dev/null || true
		local EXTRACTED_DIR
		EXTRACTED_DIR=$(find "$WORKER_TEMP" -mindepth 1 -maxdepth 1 -type d | head -n1)
		if [ -d "$EXTRACTED_DIR" ]; then
			sudo cp -f "$EXTRACTED_DIR/scrcpy" /usr/local/bin/ 2>/dev/null || true
			sudo cp -f "$EXTRACTED_DIR/scrcpy-server" /usr/local/bin/ 2>/dev/null || true
			sudo chmod 755 /usr/local/bin/scrcpy /usr/local/bin/scrcpy-server 2>/dev/null || true
		fi
		rm -rf "$WORKER_TEMP"/*
	fi

	# Genymotion
	local GENYMOTION_INSTALLER
	GENYMOTION_INSTALLER=$(find "$OTHER_SOURCES_DIR/genymotion/" -name "genymotion-*-linux_x64.run" 2>/dev/null | head -n1)
	if [ -f "$GENYMOTION_INSTALLER" ]; then
		echo "--> Installing Genymotion..."
		chmod +x "$GENYMOTION_INSTALLER"
		sudo "$GENYMOTION_INSTALLER" -y || true
	fi

	# Google Chrome Policies
	if [ -d "$OTHER_SOURCES_DIR/google_chrome" ]; then
		echo "--> Setting up Google Chrome policies..."
		sudo mkdir -p /etc/opt/chrome/policies/managed
		[ -f "$OTHER_SOURCES_DIR/google_chrome/auto_extensions.json" ] && sudo cp -f "$OTHER_SOURCES_DIR/google_chrome/auto_extensions.json" /etc/opt/chrome/policies/managed/
		if [ -f /opt/google/chrome/google-chrome ]; then
			sudo sed -i 's+exec -a "$0" "$HERE/chrome" "$@"+exec -a "$0" "$HERE/chrome" "$@" --user-data-dir --test-type --no-sandbox+g' /opt/google/chrome/google-chrome 2>/dev/null || true
		fi
	fi

	# Ollama
	if [ -d "$OTHER_SOURCES_DIR/ollama_bundle" ]; then
		local OLLAMA_ARCHIVE
		OLLAMA_ARCHIVE=$(find "$OTHER_SOURCES_DIR/ollama_bundle/" -name "ollama-linux-*.tgz" 2>/dev/null | head -n1)
		if [ -f "$OLLAMA_ARCHIVE" ]; then
			echo "--> Installing Ollama binary & service..."
			tar -xf "$OLLAMA_ARCHIVE" -C "$WORKER_TEMP" 2>/dev/null || true
			[ -f "$WORKER_TEMP/ollama" ] && sudo cp -f "$WORKER_TEMP/ollama" /usr/local/bin/ollama && sudo chmod 755 /usr/local/bin/ollama
			id -u ollama &>/dev/null || sudo useradd -r -s /bin/false -m -d /usr/share/ollama ollama 2>/dev/null || true
			cat <<-EOF | sudo tee /etc/systemd/system/ollama.service >/dev/null
[Unit]
Description=Ollama Service
After=network-online.target

[Service]
ExecStart=/usr/local/bin/ollama serve
User=ollama
Group=ollama
Restart=always
RestartSec=3

[Install]
WantedBy=default.target
EOF
			sudo systemctl daemon-reload
			sudo systemctl enable ollama 2>/dev/null || true
			sudo systemctl start ollama 2>/dev/null || true
			rm -rf "$WORKER_TEMP"/*
		fi
	fi

	# Llama.cpp
	local LLAMA_CPP_ARCHIVE
	LLAMA_CPP_ARCHIVE=$(find "$OTHER_SOURCES_DIR/llama_cpp_bundle/" -name "llama-*-bin-ubuntu-x64.zip" 2>/dev/null | head -n1)
	if [ -f "$LLAMA_CPP_ARCHIVE" ]; then
		echo "--> Installing Llama.cpp binaries..."
		unzip -q "$LLAMA_CPP_ARCHIVE" -d "$WORKER_TEMP/llama_cpp" 2>/dev/null || true
		sudo cp -f "$WORKER_TEMP/llama_cpp/"* /usr/local/bin/ 2>/dev/null || true
		sudo chmod 755 /usr/local/bin/llama-* /usr/local/bin/server 2>/dev/null || true
		rm -rf "$WORKER_TEMP"/*
	fi

	# VirtualBox Extras
	local VBOX_EXTPACK
	VBOX_EXTPACK=$(find "$OTHER_SOURCES_DIR/virtualbox/" -name "*.vbox-extpack" 2>/dev/null | head -n1)
	if [ -f "$VBOX_EXTPACK" ] && command -v VBoxManage &>/dev/null; then
		echo "--> Installing VirtualBox Extension Pack..."
		yes | sudo VBoxManage extpack install "$VBOX_EXTPACK" 2>/dev/null || true
	fi
	local VBOX_GUEST_ISO
	VBOX_GUEST_ISO=$(find "$OTHER_SOURCES_DIR/virtualbox/" -name "VBoxGuestAdditions_*.iso" 2>/dev/null | head -n1)
	if [ -f "$VBOX_GUEST_ISO" ]; then
		sudo mkdir -p /usr/share/virtualbox/
		sudo cp -f "$VBOX_GUEST_ISO" /usr/share/virtualbox/VBoxGuestAdditions.iso
	fi
	sudo usermod -aG vboxusers "$TARGET_USER" 2>/dev/null || true

	# VSCode Extensions & Setup
	if command -v code &>/dev/null && [ -d "$OTHER_SOURCES_DIR/vscode" ]; then
		echo "--> Installing VSCode extensions..."
		for ext_vsix in "$OTHER_SOURCES_DIR/vscode/extensions/"*.vsix; do
			if [ -f "$ext_vsix" ]; then
				sudo -u "$TARGET_USER" code --no-sandbox --user-data-dir "$TARGET_HOME/.config/Code" --install-extension "$ext_vsix" 2>/dev/null || true
			fi
		done

		# VSCode dependencies (shfmt, shellcheck)
		local SHFMT_BIN
		SHFMT_BIN=$(find "$OTHER_SOURCES_DIR/vscode/dependencies/" -name "shfmt_*_linux_amd64" 2>/dev/null | head -n1)
		if [ -f "$SHFMT_BIN" ]; then
			local LUMIRELL_DIR
			LUMIRELL_DIR=$(find "$TARGET_HOME/.vscode/extensions" -type d -name "lumirelle.shell-format-rev-*" 2>/dev/null | head -n 1)
			if [ -d "$LUMIRELL_DIR" ]; then
				sudo -u "$TARGET_USER" mkdir -p "$LUMIRELL_DIR/bin"
				sudo -u "$TARGET_USER" cp "$SHFMT_BIN" "$LUMIRELL_DIR/bin/"
				sudo -u "$TARGET_USER" chmod +x "$LUMIRELL_DIR/bin/"*
			fi
		fi

		local SHELLCHECK_ARCHIVE
		SHELLCHECK_ARCHIVE=$(find "$OTHER_SOURCES_DIR/vscode/dependencies/" -name "shellcheck-*.tar.xz" 2>/dev/null | head -n1)
		if [ -f "$SHELLCHECK_ARCHIVE" ]; then
			tar -xf "$SHELLCHECK_ARCHIVE" -C "$WORKER_TEMP" 2>/dev/null || true
			local TIMONWONG_DIR
			TIMONWONG_DIR=$(find "$TARGET_HOME/.vscode/extensions" -type d -name "timonwong.shellcheck-*" 2>/dev/null | head -n 1)
			if [ -d "$TIMONWONG_DIR" ]; then
				sudo -u "$TARGET_USER" mkdir -p "$TIMONWONG_DIR/bin"
				sudo -u "$TARGET_USER" cp "$WORKER_TEMP/shellcheck-"*/shellcheck "$TIMONWONG_DIR/bin/" 2>/dev/null || true
				sudo -u "$TARGET_USER" chmod +x "$TIMONWONG_DIR/bin/shellcheck" 2>/dev/null || true
			fi
			rm -rf "$WORKER_TEMP"/*
		fi

		# Setup autostart configuration for VSCode shell-formatter
		sudo mkdir -p "$TARGET_HOME/.local/bin" /etc/skel/.local/bin "$TARGET_HOME/.config/autostart" /etc/skel/.config/autostart
		cat <<-EOF | sudo tee "$TARGET_HOME/.local/bin/vscode-setup.sh" >/dev/null
#!/bin/bash
mkdir -p "\$HOME/.config/Code/User"
SETTINGS_FILE="\$HOME/.config/Code/User/settings.json"
[ ! -f "\$SETTINGS_FILE" ] && echo "{}" > "\$SETTINGS_FILE"
LUMIRELL_DIR=\$(find "\$HOME/.vscode/extensions" -type d -name "lumirelle.shell-format-rev-*" 2>/dev/null | head -n 1)
if [ -d "\$LUMIRELL_DIR" ]; then
    SHFMT_PATH=\$(find "\$LUMIRELL_DIR/bin" -name "shfmt_*" 2>/dev/null | head -n 1)
    if [ -n "\$SHFMT_PATH" ] && command -v jq &>/dev/null; then
        jq --arg path "\$SHFMT_PATH" '.["shellformat.path"] = \$path' "\$SETTINGS_FILE" > "\$SETTINGS_FILE.tmp" && mv "\$SETTINGS_FILE.tmp" "\$SETTINGS_FILE"
    fi
fi
EOF
		sudo chmod +x "$TARGET_HOME/.local/bin/vscode-setup.sh"
		sudo cp -f "$TARGET_HOME/.local/bin/vscode-setup.sh" /etc/skel/.local/bin/

		cat <<-EOF | sudo tee "$TARGET_HOME/.config/autostart/vscode-setup.desktop" >/dev/null
[Desktop Entry]
Type=Application
Exec=bash -c "$TARGET_HOME/.local/bin/vscode-setup.sh"
Hidden=false
NoDisplay=false
X-GNOME-Autostart-enabled=true
Name=VSCode Setup Script
EOF
		sudo cp -f "$TARGET_HOME/.config/autostart/vscode-setup.desktop" /etc/skel/.config/autostart/
		sudo -u "$TARGET_USER" bash "$TARGET_HOME/.local/bin/vscode-setup.sh" 2>/dev/null || true
	fi

	# agy (Google Antigravity CLI)
	FUN_INSTALL_AGY_CLI_FROM_CACHE

	rm -rf "$WORKER_TEMP"
	echo "✔ Other sources and binary tools installed from cache."
}

# SECTION - 7b. agy (Google Antigravity CLI) Installation from Cache
FUN_INSTALL_AGY_CLI_FROM_CACHE() {
	FUN_CHOICE_BLOCK_INDICATOR "Installing agy (Google Antigravity CLI) from Cache"

	local OTHER_SOURCES_DIR="$CACHE_DIR/other_sources_bundle"
	if [ ! -d "$OTHER_SOURCES_DIR" ]; then
		OTHER_SOURCES_DIR="$CACHE_DIR/other_sources"
	fi

	local AGY_DIR="$OTHER_SOURCES_DIR/agy_cli_bundle"
	if [ ! -d "$AGY_DIR" ]; then
		AGY_DIR="$OTHER_SOURCES_DIR/antigravity_cli"
	fi

	if [ -d "$AGY_DIR" ]; then
		echo "--> Installing agy (Google Antigravity CLI)..."
		if [ -f "$AGY_DIR/agy" ]; then
			sudo cp -f "$AGY_DIR/agy" /usr/local/bin/agy
			sudo chmod 777 /usr/local/bin/agy
			sudo ln -sf /usr/local/bin/agy /usr/local/bin/antigravity
			echo "✔ Installed agy binary to /usr/local/bin/agy (symlinked as /usr/local/bin/antigravity)"
		elif [ -f "$AGY_DIR/antigravity" ]; then
			sudo cp -f "$AGY_DIR/antigravity" /usr/local/bin/agy
			sudo chmod 777 /usr/local/bin/agy
			sudo ln -sf /usr/local/bin/agy /usr/local/bin/antigravity
			echo "✔ Installed agy binary to /usr/local/bin/agy (symlinked as /usr/local/bin/antigravity)"
		elif [ -f "$AGY_DIR/agy.tar.gz" ]; then
			sudo tar -xzf "$AGY_DIR/agy.tar.gz" -C /usr/local/bin antigravity 2>/dev/null || true
			[ -f /usr/local/bin/antigravity ] && sudo mv -f /usr/local/bin/antigravity /usr/local/bin/agy
			sudo chmod 777 /usr/local/bin/agy
			sudo ln -sf /usr/local/bin/agy /usr/local/bin/antigravity
			echo "✔ Extracted and installed agy to /usr/local/bin/agy"
		elif [ -f "$AGY_DIR/install.sh" ]; then
			chmod +x "$AGY_DIR/install.sh"
			bash "$AGY_DIR/install.sh" --dir /usr/local/bin 2>/dev/null || true
			sudo chmod 777 /usr/local/bin/agy 2>/dev/null || true
			sudo ln -sf /usr/local/bin/agy /usr/local/bin/antigravity 2>/dev/null || true
		fi
	else
		echo "Warning: agy CLI bundle not found in cache ($AGY_DIR)."
		return 1
	fi
}

# Backward compatibility alias
FUN_INSTALL_ANTIGRAVITY_FROM_CACHE() {
	FUN_INSTALL_AGY_CLI_FROM_CACHE
}

# SECTION - 8. UBUNTU_GNOME_VANILLA Local Assets Deployment
FUN_INSTALL_UBUNTU_GNOME_VANILLA_LOCAL_ASSETS() {
	FUN_CHOICE_BLOCK_INDICATOR "Deploying Ubuntu Vanilla GNOME Local Assets & System Services"

	local LOCAL_BUNDLE="$CACHE_DIR/local_files_bundle"

	# Android ADB Auth Keys
	local ADB_DIR="$LOCAL_BUNDLE/android_adb_keys"
	if [ -d "$ADB_DIR" ]; then
		echo "--> Deploying Android ADB auth keys..."
		sudo mkdir -p "$TARGET_HOME/.android" /etc/skel/.android
		sudo cp -rf "$ADB_DIR"/* "$TARGET_HOME/.android/" 2>/dev/null || true
		sudo cp -rf "$ADB_DIR"/* /etc/skel/.android/ 2>/dev/null || true
		sudo chown -R "$TARGET_USER:$TARGET_USER" "$TARGET_HOME/.android" 2>/dev/null || true
		sudo chmod 600 "$TARGET_HOME/.android/adbkey" /etc/skel/.android/adbkey 2>/dev/null || true
	fi

	# Piper TTS Models
	local PIPER_DIR="$LOCAL_BUNDLE/piper_tts_models"
	if [ -d "$PIPER_DIR" ]; then
		echo "--> Deploying Piper TTS models..."
		sudo mkdir -p /usr/local/bin/xtts/models/
		sudo cp -rf "$PIPER_DIR"/* /usr/local/bin/xtts/models/ 2>/dev/null || true
		sudo chmod -R 777 /usr/local/bin/xtts/models/ 2>/dev/null || true
	fi

	# GIMP Plugins
	local GIMP_DIR="$LOCAL_BUNDLE/gimp_plugins"
	if [ -d "$GIMP_DIR" ]; then
		echo "--> Deploying GIMP plugins..."
		local GIMP_VER="2.10"
		sudo mkdir -p "$TARGET_HOME/.config/GIMP/$GIMP_VER/plug-ins" "/etc/skel/.config/GIMP/$GIMP_VER/plug-ins"
		sudo cp -rf "$GIMP_DIR"/* "$TARGET_HOME/.config/GIMP/$GIMP_VER/plug-ins/" 2>/dev/null || true
		sudo cp -rf "$GIMP_DIR"/* "/etc/skel/.config/GIMP/$GIMP_VER/plug-ins/" 2>/dev/null || true
		sudo chmod -R 777 "$TARGET_HOME/.config/GIMP" "/etc/skel/.config/GIMP" 2>/dev/null || true
	fi

	# Media & Wallpapers
	local MEDIA_DIR="$LOCAL_BUNDLE/media"
	if [ -d "$MEDIA_DIR" ]; then
		echo "--> Deploying wallpapers and Hidamari video assets..."
		sudo mkdir -p /usr/share/backgrounds/ "$TARGET_HOME/Videos/Hidamari" /etc/skel/Videos/Hidamari
		if [ -d "$MEDIA_DIR/backgrounds" ]; then
			sudo cp -rf "$MEDIA_DIR/backgrounds"/* /usr/share/backgrounds/ 2>/dev/null || true
		fi
		if [ -d "$MEDIA_DIR/videos" ]; then
			sudo cp -rf "$MEDIA_DIR/videos"/* "$TARGET_HOME/Videos/Hidamari/" 2>/dev/null || true
			sudo cp -rf "$MEDIA_DIR/videos"/* /etc/skel/Videos/Hidamari/ 2>/dev/null || true
		fi
		sudo chmod -R 777 "$TARGET_HOME/Videos/Hidamari" /etc/skel/Videos/Hidamari 2>/dev/null || true
	fi

	# System Policies & Keyboard Settings
	local SYS_DIR="$LOCAL_BUNDLE/system_configs"
	if [ -d "$SYS_DIR" ]; then
		[ -f "$SYS_DIR/org.freedesktop.UDisks2.policy" ] && sudo cp -f "$SYS_DIR/org.freedesktop.UDisks2.policy" /usr/share/polkit-1/actions/
		[ -f "$SYS_DIR/keyboard" ] && sudo cp -f "$SYS_DIR/keyboard" /etc/default/keyboard
	fi

	# Virtualization Groups
	echo "--> Configuring virtualization user groups (libvirt, kvm, vboxusers)..."
	sudo usermod -aG libvirt "$TARGET_USER" 2>/dev/null || true
	sudo usermod -aG libvirt-qemu "$TARGET_USER" 2>/dev/null || true
	sudo usermod -aG kvm "$TARGET_USER" 2>/dev/null || true
	sudo sed -i 's/#EXTRA_GROUPS=.*/EXTRA_GROUPS="vboxusers disk libvirt libvirt-qemu kvm"/' /etc/adduser.conf 2>/dev/null || true
	sudo sed -i 's/#ADD_EXTRA_GROUPS=.*/ADD_EXTRA_GROUPS=1/' /etc/adduser.conf 2>/dev/null || true

	# Systemd Boot-Time Command Runner Service
	echo "--> Setting up boot-time configuration service..."
	sudo mkdir -p /etc/systemd/system/CUST-SYSD
	cat <<'EOF' | sudo tee /etc/systemd/system/CUST-SYSD/C-CO-OM-MA-AN-ND-DS-S-TO-RUN-AT-BOOT-UP.bash >/dev/null
#!/bin/bash
sudo dpkg --configure -a
sudo systemctl start libvirtd 2>/dev/null || true
sudo update-icon-caches /usr/share/icons/* 2>/dev/null || true
sudo systemctl restart smbd nmbd 2>/dev/null || true

FLAG_FILE="/var/lib/add_user_to_kvm_groups_done"
if [ ! -f "$FLAG_FILE" ]; then
    PRIMARY_USER=$(awk -F: '$3 >= 1000 && $6 ~ /^\/home\// {print $1; exit}' /etc/passwd)
    if [ -n "$PRIMARY_USER" ]; then
        usermod -aG libvirt "$PRIMARY_USER" 2>/dev/null || true
        usermod -aG libvirt-qemu "$PRIMARY_USER" 2>/dev/null || true
        usermod -aG kvm "$PRIMARY_USER" 2>/dev/null || true
        touch "$FLAG_FILE"
    fi
fi
EOF
	cat <<EOF | sudo tee /etc/systemd/system/CUST-SYSD/C-CO-OM-MA-AN-ND-DS-S-TO-RUN-AT-BOOT-UP.service >/dev/null
[Unit]
Description=Run script at startup after all systemd services are loaded
After=multi-user.target

[Service]
ExecStart=/etc/systemd/system/CUST-SYSD/C-CO-OM-MA-AN-ND-DS-S-TO-RUN-AT-BOOT-UP.bash
Restart=on-failure
RestartSec=5

[Install]
WantedBy=default.target
EOF
	sudo chmod +x /etc/systemd/system/CUST-SYSD/C-CO-OM-MA-AN-ND-DS-S-TO-RUN-AT-BOOT-UP.bash
	sudo systemctl daemon-reload
	sudo systemctl enable C-CO-OM-MA-AN-ND-DS-S-TO-RUN-AT-BOOT-UP.service 2>/dev/null || true
	sudo systemctl start C-CO-OM-MA-AN-ND-DS-S-TO-RUN-AT-BOOT-UP.service 2>/dev/null || true

	echo "✔ Local assets and system configurations deployed."
}

# SECTION - 9. UBUNTU_GNOME_VANILLA Complete Installation from Cache
FUN_INSTALL_UBUNTU_GNOME_VANILLA_FROM_CACHE() {
	FUN_CHOICE_BLOCK_INDICATOR "UBUNTU_GNOME_VANILLA: Wares for Ubuntu Vanilla [GNOME DE] from Cache"
	FUN_INSTALL_APT_PACKAGES_FROM_CACHE
	FUN_INSTALL_OTHER_SOURCES_FROM_CACHE
	FUN_INSTALL_UBUNTU_GNOME_VANILLA_LOCAL_ASSETS
	echo "✔ UBUNTU_GNOME_VANILLA installation completed successfully from cache."
}

# SECTION - 10. UBUNTU_GNOME_FULL_SEND: Full Send from Cache (Options UBUNTU_GNOME_VANILLA + 3 + 7 + 13 + 14 + WOL)
FUN_INSTALL_UBUNTU_GNOME_FULL_SEND_FROM_CACHE() {
	FUN_CHOICE_BLOCK_INDICATOR "UBUNTU_GNOME_FULL_SEND from Cache (UBUNTU_GNOME_VANILLA + 3 + 7 + 13 + 14 + WOL)"
	FUN_INSTALL_UBUNTU_GNOME_VANILLA_FROM_CACHE
	FUN_INSTALL_MANUAL_WARES_FROM_CACHE
	FUN_INSTALL_GNOME_PANEL_CONFIGS_FROM_CACHE
	FUN_INSTALL_CUSTOM_SCRIPTS_FROM_CACHE
	FUN_INSTALL_WARES_INCLUDED_FROM_CACHE
	FUN_INSTALL_WOL_FROM_CACHE
	echo "✔ UBUNTU_GNOME_FULL_SEND completed successfully from cache!"
}

# SECTION - 11. Gaming Environment Installation from Cache
FUN_INSTALL_GAMING_FROM_CACHE() {
	FUN_CHOICE_BLOCK_INDICATOR "Gaming Environment from Cache (Flatpaks, Emulators, Cores & BIOS)"

	local GAMING_BUNDLE_DIR="$CACHE_DIR/gaming_bundle"
	local LOCAL_FILES_BUNDLE_DIR="$CACHE_DIR/local_files_bundle"
	local WORKER_TEMP
	WORKER_TEMP=$(mktemp -d)
	chmod -R 777 "$WORKER_TEMP"

	# Install Offline Flatpak Gaming Bundles
	if [ -d "$GAMING_BUNDLE_DIR/flatpak_gaming_bundles/OSTREE_FLATPAK_BUNDLES" ]; then
		echo "--> Configuring offline Flatpak repository..."
		sudo flatpak remote-add --if-not-exists --user offline-gaming-repo "$GAMING_BUNDLE_DIR/flatpak_gaming_bundles" 2>/dev/null || true
		for app in io.github.ryubing.Ryujinx org.DolphinEmu.dolphin-emu org.ppsspp.PPSSPP org.libretro.RetroArch; do
			echo "Installing Flatpak $app..."
			sudo flatpak install -y --user offline-gaming-repo "$app" 2>/dev/null || true
		done
	fi

	# Install RetroArch Cores
	if [ -d "$GAMING_BUNDLE_DIR/emulator_assets/retroarch_cores" ]; then
		echo "--> Installing RetroArch cores..."
		mkdir -p "$TARGET_HOME/.var/app/org.libretro.RetroArch/config/retroarch/cores" "/etc/skel/.var/app/org.libretro.RetroArch/config/retroarch/cores"
		cp -f "$GAMING_BUNDLE_DIR/emulator_assets/retroarch_cores/"*.so "$TARGET_HOME/.var/app/org.libretro.RetroArch/config/retroarch/cores/" 2>/dev/null || true
		cp -f "$GAMING_BUNDLE_DIR/emulator_assets/retroarch_cores/"*.so "/etc/skel/.var/app/org.libretro.RetroArch/config/retroarch/cores/" 2>/dev/null || true
	fi

	# Build Dolphin from source if available
	if [ -d "$GAMING_BUNDLE_DIR/emulator_assets/dolphin_source" ]; then
		echo "--> Building Dolphin Emulator from source..."
		(
			cd "$GAMING_BUNDLE_DIR/emulator_assets/dolphin_source" || exit 1
			mkdir -p Build && cd Build || exit 1
			cmake .. && make -j"$(nproc)" && sudo make install
		) || echo "Warning: Dolphin build from source encountered issues."
	fi

	# Deploy Gaming Assets (Xemu BIOS/HDD, Ryujinx Prodkeys/Firmware)
	local GAMING_LOCAL="$LOCAL_FILES_BUNDLE_DIR/gaming_assets"
	if [ -d "$GAMING_LOCAL" ]; then
		echo "--> Deploying emulator BIOS, firmware, and product keys..."
		local XEMU_ZIP
		XEMU_ZIP=$(find "$GAMING_LOCAL" -name "XEMU_XBOX_FILES.zip" 2>/dev/null | head -n1)
		if [ -f "$XEMU_ZIP" ]; then
			7z x "$XEMU_ZIP" -o"$WORKER_TEMP" -y 2>/dev/null || true
			mkdir -p "$TARGET_HOME/.local/share/xemu/xemu/" /etc/skel/.local/share/xemu/xemu/
			cp -f "$WORKER_TEMP/BIOS/Complex_4627v1.03.bin" "$TARGET_HOME/.local/share/xemu/xemu/" 2>/dev/null || true
			cp -f "$WORKER_TEMP/Boot_ROM_image/mcpx_1.0.bin" "$TARGET_HOME/.local/share/xemu/xemu/" 2>/dev/null || true
			cp -f "$WORKER_TEMP/Pre_built_Xbox_HDD_image/xbox_hdd.qcow2" "$TARGET_HOME/.local/share/xemu/xemu/" 2>/dev/null || true
			cp -f "$WORKER_TEMP/BIOS/Complex_4627v1.03.bin" /etc/skel/.local/share/xemu/xemu/ 2>/dev/null || true
			cp -f "$WORKER_TEMP/Boot_ROM_image/mcpx_1.0.bin" /etc/skel/.local/share/xemu/xemu/ 2>/dev/null || true
			cp -f "$WORKER_TEMP/Pre_built_Xbox_HDD_image/xbox_hdd.qcow2" /etc/skel/.local/share/xemu/xemu/ 2>/dev/null || true
			rm -rf "$WORKER_TEMP"/*
		fi

		# Ryujinx Prodkeys and Firmware
		local KEYS_7Z
		KEYS_7Z=$(find "$GAMING_LOCAL" -name "NINTENDO-SWITCH-PRODKEYS-*.7z" 2>/dev/null | head -n1)
		local FW_7Z
		FW_7Z=$(find "$GAMING_LOCAL" -name "NINTENDO-SWITCH-FIRMWARE-*.7z" 2>/dev/null | head -n1)
		if [ -f "$KEYS_7Z" ]; then
			7z x "$KEYS_7Z" -o"$WORKER_TEMP" -y 2>/dev/null || true
			mkdir -p "$TARGET_HOME/.var/app/io.github.ryubing.Ryujinx/config/Ryujinx/system" /etc/skel/.var/app/io.github.ryubing.Ryujinx/config/Ryujinx/system
			cp -rf "$WORKER_TEMP/NINTENDO-SWITCH-PRODKEYS-"*/* "$TARGET_HOME/.var/app/io.github.ryubing.Ryujinx/config/Ryujinx/system/" 2>/dev/null || true
			cp -rf "$WORKER_TEMP/NINTENDO-SWITCH-PRODKEYS-"*/* /etc/skel/.var/app/io.github.ryubing.Ryujinx/config/Ryujinx/system/ 2>/dev/null || true
			rm -rf "$WORKER_TEMP"/*
		fi
		if [ -f "$FW_7Z" ]; then
			7z x "$FW_7Z" -o"$WORKER_TEMP" -y 2>/dev/null || true
			mkdir -p "$TARGET_HOME/.var/app/io.github.ryubing.Ryujinx/config/Ryujinx/system" /etc/skel/.var/app/io.github.ryubing.Ryujinx/config/Ryujinx/system
			cp -rf "$WORKER_TEMP/NINTENDO-SWITCH-FIRMWARE-"* "$TARGET_HOME/.var/app/io.github.ryubing.Ryujinx/config/Ryujinx/system/" 2>/dev/null || true
			cp -rf "$WORKER_TEMP/NINTENDO-SWITCH-FIRMWARE-"* /etc/skel/.var/app/io.github.ryubing.Ryujinx/config/Ryujinx/system/ 2>/dev/null || true
			rm -rf "$WORKER_TEMP"/*
		fi
	fi

	rm -rf "$WORKER_TEMP"
	echo "✔ Gaming environment installed successfully from cache."
}

# SECTION - 12. Install Everything (Full Send + Gaming)
FUN_INSTALL_EVERYTHING_FROM_CACHE() {
	FUN_CHOICE_BLOCK_INDICATOR "Installing EVERYTHING from Cache (Full Send + Gaming)"
	FUN_INSTALL_UBUNTU_GNOME_FULL_SEND_FROM_CACHE
	FUN_INSTALL_GAMING_FROM_CACHE
	echo "✔ EVERYTHING installed successfully from cache!"
}

# Backward compatibility alias
FUN_WARES_FOR_GNOME_AND_MATE_DE_FROM_CACHE() {
	FUN_INSTALL_EVERYTHING_FROM_CACHE
}

# --- MAIN EXECUTION FLOW ---

# Sudo session keep-alive
sudo -v
while true; do
	sudo -n true
	sleep 60
	kill -0 "$$" || exit
done 2>/dev/null &
SUDO_KEEPALIVE_PID=$!

# Support command line parameters: $1 = ACTION, $2 = CACHE_DIR
ARG_ACTION="$1"
if [ -n "$2" ]; then
	CACHE_DIR="$2"
fi

get_cache_dir

if [ -n "$ARG_ACTION" ]; then
	CHOICE="$ARG_ACTION"
else
	CHOICE=$(whiptail --title "Offline Cache Installer (Option 16)" --menu "Select an installation task from cache:" 0 0 11 \
		"FULL_SEND" "Ubuntu GNOME Full Send (UBUNTU_GNOME_VANILLA + 3 + 7 + 13 + 14 + WOL)" \
		"UBUNTU_GNOME_VANILLA" "Option UBUNTU_GNOME_VANILLA: Wares for Ubuntu Vanilla [GNOME DE]" \
		"CHOICE_3" "Option 3: Manually installed Wares Only [.DEB Files]" \
		"CHOICE_7" "Option 7: COPY GNOME PANEL SETTINGS & APP CONFIGS TO /ETC/SKEL" \
		"CHOICE_13" "Option 13: Install custom shell scripts to /bin (chmod 777)" \
		"CHOICE_14" "Option 14: Install WARES-INCLUDED to \$HOME and to /etc/skel" \
		"CHOICE_WOL" "Option WOL: Copy Wake On LAN Targets to /bin" \
		"AGY" "Install agy (Google Antigravity CLI) from cache" \
		"GAMING" "Install Gaming Environment (Flatpaks, Emulators, Cores, Assets)" \
		"INSTALL_ALL" "Install EVERYTHING from Cache (Full Send + Gaming)" \
		"EXIT" "Exit" 3>&1 1>&2 2>&3)
fi

case $CHOICE in
"FULL_SEND")
	FUN_INSTALL_UBUNTU_GNOME_FULL_SEND_FROM_CACHE
	;;
"UBUNTU_GNOME_VANILLA")
	FUN_INSTALL_UBUNTU_GNOME_VANILLA_FROM_CACHE
	;;
"CHOICE_3" | "3")
	FUN_INSTALL_MANUAL_WARES_FROM_CACHE
	;;
"CHOICE_7" | "7")
	FUN_INSTALL_GNOME_PANEL_CONFIGS_FROM_CACHE
	;;
"CHOICE_13" | "13")
	FUN_INSTALL_CUSTOM_SCRIPTS_FROM_CACHE
	;;
"CHOICE_14" | "14")
	FUN_INSTALL_WARES_INCLUDED_FROM_CACHE
	;;
"CHOICE_WOL" | "WOL")
	FUN_INSTALL_WOL_FROM_CACHE
	;;
"AGY" | "ANTIGRAVITY" | "AGY_BUNDLE")
	FUN_INSTALL_AGY_CLI_FROM_CACHE
	;;
"GAMING")
	FUN_INSTALL_GAMING_FROM_CACHE
	;;
"INSTALL_ALL")
	FUN_INSTALL_EVERYTHING_FROM_CACHE
	;;
"EXIT" | *)
	echo "Exiting installation."
	kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
	exit 0
	;;
esac

kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true

whiptail --title "Complete" --msgbox "Offline cache installation task '$CHOICE' finished successfully! A reboot is recommended to apply all changes." 8 78
