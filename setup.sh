#!/bin/bash

if [[ ! -f "backup_setup.sh" ]]; then
    cp setup.sh backup_setup.sh
fi

set -Ee

VERSION="v0.2.26" 

error_handler() {
    printf "\nError occured while executing \"$BASH_COMMAND\" at line: $BASH_LINENO\n" >&2
    local exclude_end="$BASH_LINENO"
    local exclude_start="$(grep -Pn '^#START_EXECUTION_FLAG$' setup.sh | cut -d: -f1)"
    ((exclude_start+=1))
    ((exclude_end-=1))
    if [[ "$exclude_start" -le "$exclude_end" ]]; then
        echo "${exclude_start},${exclude_end}d"
        sed -i "${exclude_start},${exclude_end}d" setup.sh
    fi
}

trap error_handler ERR

declare -A config

# Packages Constants
config["applications:system"]="base linux linux-firmware sudo grub dosfstools mtools networkmanager git less base-devel cliphist unzip unrar 7zip noto-fonts-emoji ttf-jetbrains-mono-nerd zsh zsh-autosuggestions zsh-syntax-highlighting ssh-tools power-profiles-daemon fuse firewalld"

config["applications:other"]="helix zed starship aria2 rustup vlc telegram-desktop thunderbird rhythmbox libreoffice-fresh proxychains-ng"

config["desktop_environment:kde"]="plasma-login-manager breeze breeze-gtk breeze-plymouth drkonqi kde-gtk-config kinfocenter kmenuedit kpipewire kscreen kscreenlocker ksystemstats kwin libkscreen libksysguard ocean-sound-theme plasma-desktop plasma-disks plasma-firewall plasma-nm plasma-pa plasma-systemmonitor plasma-workspace plasma-workspace-wallpapers plymouth-kcm polkit-kde-agent powerdevil print-manager systemsettings ark dolphin elisa ffmpegthumbs gwenview kamera kcalc kclock kdeconnect konsole okular partitionmanager spectacle system-config-printer"
config["desktop_environment:gnome"]=""
config["desktop_environment:xfce"]=""
config["desktop_environment:hyprland"]="hyprland uwsm greetd-regreet kitty  pipewire wireplumber dunst libnotify xdg-desktop-portal-hyprland xdg-desktop-portal-gtk hyprpolkitagent qt5-wayland qt6-wayland waybar hyprpaper rofi brightnessctl"

config["extra:cpu:amd"]="amd-ucode"
config["extra:cpu:intel"]="intel-ucode"
config["extra:gpu:amd"]="vulkan-radeon"
config["extra:gpu:intel"]="vulkan-intel"
config["extra:gpu:nvidia"]="nvidia-open"
config["extra:gpu:nvidia_legacy"]="nvidia-580xx-dkms linux-headers"
config["extra:os:dual"]="os-prober ntfs-3g"
config["extra:os:uefi"]="efibootmgr"

###

# Installation Packages
config["installation_packages"]="${config["applications:system"]}"
config["installation_packages"]="${config["installation_packages"]} ${config["applications:other"]}"
config["installation_packages"]="${config["installation_packages"]} ${config["desktop_environment:kde"]}"
config["installation_packages"]="${config["installation_packages"]} ${config["extra:cpu:amd"]}"
# config["installation_packages"]="${config["installation_packages"]} ${config["extra:gpu:intel"]}"
# config["installation_packages"]="${config["installation_packages"]} ${config["extra:gpu:nvidia"]}"
config["installation_packages"]="${config["installation_packages"]} ${config["extra:os:dual"]}"
# config["installation_packages"]="${config["installation_packages"]} ${config["extra:os:uefi"]}"
###

# Configurations
config["disk_name"]="/dev/sda"
# config["uefi_partition"]="null"
# config["boot_partition"]="null"
config["root_partition"]="/dev/sda1"
config["home_partition"]="/dev/sda2"
config["swap_partition"]="/dev/sda3"
# config["boot_partition_format"]="ext4"
config["root_partition_format"]="ext4"
# config["home_partition_format"]="ext4"
config["mirror_country"]="Iran"
config["region_city"]="Asia/Tehran"
config["system_name"]=""
config["username"]=""

print_title() {
    sleep 1
    local title="$1"
    printf "\n<=== $title (%02d/%02d | $((current_step / total_steps))%%) ===>\n" "$current_step" "$total_steps"
    ((current_step+=1))
    sleep 1
}

print_subtitle() {
    sleep 1
    local title="$1"
    printf "\n===> $title <===\n"
    ((current_step+=1))
    sleep 1
}

print_logo() {    
    printf "\n#######################################\n"
    printf "###### Arch Linux Setup - $VERSION ######\n"
    printf "#######################################\n\n"
}

find_and_save_good_mirrors() {
    local mirror_country="$1"
    local saving_path="$2"

    reflector --latest 10 --country "$mirror_country" --protocol https --sort rate --save "$saving_path"
    # reflector --latest 10 --protocol https --sort rate --save "$saving_path"
}

config_pacman() {
    local saving_path="$1"
    sed -i -e "s/#Color/Color/" "$saving_path" -e "s/#VerbosePkgLists/VerbosePkgLists\nILoveCandy/" "$saving_path"
}

current_step=1
total_steps=$(grep -oP "print_title\s*\"(\s|\w)*\"" setup.sh | wc -l)

print_logo

#START_EXECUTION_FLAG

# fdisk "${config["disk_name"]}"
timedatectl

print_title "Formatting Selected Partitions"

# mkfs.fat -F32 "${config["uefi_partition"]}"
# mkfs."${config["boot_partition_format"]}" "${config["boot_partition"]}"
mkfs."${config["root_partition_format"]}" "${config["root_partition"]}"
# mkfs."${config["home_partition_format"]}" "${config["home_partition"]}"
mkswap "${config["swap_partition"]}"
swapon "${config["swap_partition"]}"

print_title "Mounting Available Partitions"

mount "${config["root_partition"]}" /mnt
print_subtitle "Mounted [Root] (${config["root_partition"]}) At [/mnt]"

# mkdir /mnt/boot
# mount "${config["boot_partition"]}" /mnt/boot
# print_subtitle "Mounted [Boot] (${config["boot_partition"]}) At [/mnt/boot]"

# mkdir /mnt/boot/EFI
# mount "${config["uefi_partition"]}" /mnt/boot/EFI
# print_subtitle "Mounted [UEFI] (${config["uefi_partition"]}) At [/mnt/boot/EFI]"

mkdir /mnt/home
mount "${config["home_partition"]}" /mnt/home
print_subtitle "Mounted [Home] (${config["home_partition"]}) At [/mnt/home]"

print_title "Finding Some Good Mirrors"
find_and_save_good_mirrors "${config["mirror_country"]}" "/etc/pacman.d/mirrorlist"

print_title "Beutifying And Enabling Parallel Downloads For Pacman"
config_pacman "/etc/pacman.conf"

print_title "Installing Packages"
pacstrap -K /mnt ${config["installation_packages"]}

print_title "Finding Some Good Mirrors (On Local Machine's Disk)"
find_and_save_good_mirrors "${config["mirror_country"]}" "/mnt/etc/pacman.d/mirrorlist"

print_title "Beutifying And Enabling Parallel Downloads For Pacman (On Local Machine's Disk)"
config_pacman "/mnt/etc/pacman.conf"

print_title "Configuring Desktop Environment"
arch-chroot /mnt systemctl enable plasmalogin.service

print_title "Generating File System Table"
genfstab -U /mnt > /mnt/etc/fstab

print_title "Setting Time Zone"
arch-chroot /mnt ln -sf "/usr/share/zoneinfo/${config["region_city"]}" /etc/localtime

print_title "Setting Hardware Clock"
arch-chroot /mnt hwclock --systohc

print_title "Generating Locales"
sed -i "s/#en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/g" /mnt/etc/locale.gen
arch-chroot /mnt locale-gen
echo "LANG=en_US.UTF-8" > /mnt/etc/locale.conf

print_title "Setting System Name In Config Files"
echo "${config["system_name"]}" > "/mnt/etc/hostname"
echo "127.0.0.1    localhost\n::1          localhost\n127.0.1.1    ${config["system_name"]}.localdomain    ${config["system_name"]}" > "/mnt/etc/hosts"

print_title "Creating User And Setting It's Configs"
arch-chroot /mnt useradd -m "${config["username"]}"
arch-chroot /mnt usermod -aG wheel "${config["username"]}"
sed -i "s/# %wheel ALL=(ALL:ALL) ALL/%wheel ALL=(ALL:ALL) ALL/g" /mnt/etc/sudoers

print_title "Setting Root & User Password"
print_subtitle "Root Password"
arch-chroot /mnt passwd
print_subtitle "User Password"
arch-chroot /mnt passwd "${config["username"]}"

print_title "Installing GRUB"
# arch-chroot /mnt grub-install --target=x86_64-efi --bootloader-id=grub_uefi --recheck
arch-chroot /mnt grub-install --target=i386-pc "${config["disk_name"]}"
# sed -i "s/GRUB_TIMEOUT=5/GRUB_TIMEOUT=0/" /mnt/etc/default/grub
sed -i "s/GRUB_CMDLINE_LINUX_DEFAULT=\"loglevel=3 quiet\"/GRUB_CMDLINE_LINUX_DEFAULT=\"loglevel=3\"/" /mnt/etc/default/grub
sed -i "s/#GRUB_DISABLE_OS_PROBER=false/GRUB_DISABLE_OS_PROBER=false/" /mnt/etc/default/grub
arch-chroot /mnt grub-mkconfig -o /boot/grub/grub.cfg

print_title "Enabling NetworkManager Service"
arch-chroot /mnt systemctl enable NetworkManager

print_title "Enabling firewalld Service"
arch-chroot /mnt systemctl enable firewalld

print_title "Installing Paru AUR Helper"
arch-chroot -u "${config["username"]}" /mnt git clone https://aur.archlinux.org/paru-bin.git /home/"${config["username"]}"/paru-bin
arch-chroot -u "${config["username"]}" /mnt bash -c "cd /home/"${config["username"]}"/paru-bin && makepkg -si"
rm -r /mnt/home/"${config["username"]}"/paru-bin

print_title "Configuring Some Nvidia GPU Settings"
echo "options nvidia_drm modeset=1" > /mnt/etc/modprobe.d/nvidia.conf
# sed -i "s/MODULES=()/MODULES=(i915 nvidia nvidia_modeset nvidia_uvm nvidia_drm)/" /mnt/etc/mkinitcpio.conf
sed -i "s/MODULES=()/MODULES=(nvidia nvidia_modeset nvidia_uvm nvidia_drm)/g" /mnt/etc/mkinitcpio.conf
arch-chroot /mnt mkinitcpio -P

print_title "Installing Some Fonts"
mkdir -p /mnt/usr/local/share/fonts/e/
cp ./backup/estedad-5.0/* /mnt/usr/local/share/fonts/e/

print_title "Configuring Arabic and Persian Fonts"
cat << EOF >> /mnt/etc/fonts/conf.d/99-arabic-persian-font.conf
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "fonts.dtd">
<fontconfig>
    <!-- Persian -->
    <match>
        <test name="lang" compare="contains">
            <string>fa</string>
        </test>
        <edit name="family" mode="prepend" binding="strong">
            <string>Estedad</string>
        </edit>
    </match>

    <!-- Arabic -->
    <match>
        <test name="lang" compare="contains">
            <string>ar</string>
        </test>
        <edit name="family" mode="prepend" binding="strong">
            <string>Estedad</string>
        </edit>
    </match>
</fontconfig>
EOF
arch-chroot -u "${config["username"]}" /mnt sudo fc-cache -f

print_title "Changing The Shell & Restoring Configurations (ZSH, KDE Settings)"
arch-chroot -u "${config["username"]}" /mnt chsh -s $(which zsh)
arch-chroot /mnt chsh -s $(which zsh)
cp -r ./backup/dot_files/. /mnt/home/"${config["username"]}"/
cp -r ./backup/dot_files/. /mnt/root/
chown -R 1000:1000 "/mnt/home/${config["username"]}"

print_title "Creating Desktop Directory"
mkdir -p /mnt/home/"${config["username"]}"/Desktop
chown -R 1000:1000 "/mnt/home/${config["username"]}/Desktop"

print_title "Creating Post Script"
cat << EOF >> /mnt/home/"${config["username"]}"/Desktop/post_script.sh
#!/bin/bash
EOF

# print_title "Adding RTL8821CE Driver Installation to Post Script"
# arch-chroot /mnt sudo pacman -Syu linux-headers dkms bc --needed
# arch-chroot -u "${config["username"]}" /mnt git clone https://github.com/tomaspinho/rtl8821ce.git /home/"${config["username"]}"/Desktop/rtl8821ce
# cat << EOF >> /mnt/home/"${config["username"]}"/Desktop/post_script.sh
# cd /home/${config["username"]}/Desktop/rtl8821ce
# sudo ./dkms-remove.sh
# sudo ./dkms-install.sh
# cd ..
# sudo rm -r /home/${config["username"]}/Desktop/rtl8821ce
# echo 'blacklist rtw88_8821ce' | sudo tee /etc/modprobe.d/blacklist.conf
# EOF

print_title "Adding Canon Printer Driver (cnrdrvcups-lb) Installation to Post Script"
cat << EOF >> /mnt/home/"${config["username"]}"/Desktop/post_script.sh
paru -Syu cups cnrdrvcups-lb --needed
sudo systemctl enable cups
EOF

print_title "Adding Legacy Nvidia Installation to Post Script"
cat << EOF >> /mnt/home/"${config["username"]}"/Desktop/post_script.sh
paru -Syu ${config["extra:gpu:nvidia_legacy"]} --needed
EOF

# print_title "Adding Nvidia Prime and switcheroo-control Installation to Post Script"
# cat << EOF >> /mnt/home/"${config["username"]}"/Desktop/post_script.sh
# pacman -Syu nvidia-prime switcheroo-control --needed
sudo systemctl enable switcheroo-control
# EOF

print_title "Adding Visual Studio Code Installation to Post Script"
cat << EOF >> /mnt/home/"${config["username"]}"/Desktop/post_script.sh
paru -Syu visual-studio-code-bin --needed
EOF

print_title "Making Post Script Executable"
chmod +x /mnt/home/"${config["username"]}"/Desktop/post_script.sh

print_title "Installing Some Useful Applications"

print_subtitle "Creating Applications Directory"
arch-chroot -u "${config["username"]}" /mnt mkdir -p /home/"${config["username"]}"/Applications/

print_subtitle "Installing Zen Browser"
arch-chroot -u "${config["username"]}" /mnt aria2c --continue=true "https://github.com/zen-browser/desktop/releases/latest/download/zen.linux-x86_64.tar.xz" -d "/home/"${config["username"]}"/Applications"
arch-chroot -u "${config["username"]}" /mnt mkdir -p "/home/"${config["username"]}"/Applications/zen"
arch-chroot -u "${config["username"]}" /mnt tar -xf "/home/"${config["username"]}"/Applications/zen.linux-x86_64.tar.xz" -C "/home/"${config["username"]}"/Applications/zen"

print_subtitle "Installing Super Productivity"
arch-chroot -u "${config["username"]}" /mnt aria2c --continue=true "https://github.com/johannesjo/super-productivity/releases/latest/download/superProductivity-x86_64.AppImage" -d "/home/"${config["username"]}"/Applications"

print_subtitle "Installing Hiddify"
arch-chroot -u "${config["username"]}" /mnt aria2c --continue=true "https://github.com/hiddify/hiddify-app/releases/latest/download/Hiddify-Linux-x64.AppImage" -d "/home/"${config["username"]}"/Applications"

print_subtitle "Installing Defyx"
arch-chroot -u "${config["username"]}" /mnt aria2c --continue=true "https://github.com/UnboundTechCo/defyxVPN/releases/latest/download/DefyxVPN-Linux.AppImage" -d "/home/"${config["username"]}"/Applications"

print_subtitle "Installing PattN"
arch-chroot -u "${config["username"]}" /mnt aria2c --continue=true "https://github.com/patterniha/PattN/releases/latest/download/PattN-linux-64-aot.zip" -d "/home/"${config["username"]}"/Applications"
arch-chroot -u "${config["username"]}" /mnt mkdir -p "/home/"${config["username"]}"/Applications/pattn"
arch-chroot -u "${config["username"]}" /mnt unzip "/home/"${config["username"]}"/Applications/PattN-linux-64-aot.zip" -d "/home/"${config["username"]}"/Applications/pattn"

print_subtitle "Installing Aether"
arch-chroot -u "${config["username"]}" /mnt aria2c --continue=true "https://github.com/CluvexStudio/Aether/releases/latest/download/aether-linux-x86_64.tar.gz" -d "/home/"${config["username"]}"/Applications"
arch-chroot -u "${config["username"]}" /mnt mkdir -p "/home/"${config["username"]}"/Applications/aether"
arch-chroot -u "${config["username"]}" /mnt tar -xf "/home/"${config["username"]}"/Applications/aether-linux-x86_64.tar.gz" -C "/home/"${config["username"]}"/Applications/aether"

print_subtitle "Installing MHRV-RS"
arch-chroot -u "${config["username"]}" /mnt aria2c --continue=true "https://github.com/therealaleph/MasterHttpRelayVPN-RUST/releases/latest/download/mhrv-rs-linux-amd64.tar.gz" -d "/home/"${config["username"]}"/Applications"
arch-chroot -u "${config["username"]}" /mnt mkdir -p "/home/"${config["username"]}"/Applications/mhrv-rs"
arch-chroot -u "${config["username"]}" /mnt tar -xf "/home/"${config["username"]}"/Applications/mhrv-rs-linux-amd64.tar.gz" -C "/home/"${config["username"]}"/Applications/mhrv-rs"

print_subtitle "Installing Logseq (v2.0.4)"
arch-chroot -u "${config["username"]}" /mnt aria2c --continue=true "https://github.com/logseq/logseq/releases/download/2.0.4/Logseq-linux-x86_64-2.0.4.zip" -d "/home/"${config["username"]}"/Applications"
arch-chroot -u "${config["username"]}" /mnt mkdir -p "/home/"${config["username"]}"/Applications/logseq"
arch-chroot -u "${config["username"]}" /mnt unzip "/home/"${config["username"]}"/Applications/Logseq-linux-x86_64-2.0.4.zip" -d "/home/"${config["username"]}"/Applications/logseq"

print_subtitle "Installing The Feed (v0.46.0-rc6)"
arch-chroot -u "${config["username"]}" /mnt mkdir -p "/home/"${config["username"]}"/Applications/thefeed"
arch-chroot -u "${config["username"]}" /mnt aria2c --continue=true "https://github.com/sartoopjj/thefeed/releases/download/v0.46.0-rc6/thefeed-client-v0.46.0-rc6-linux-amd64" -d "/home/"${config["username"]}"/Applications/thefeed"

print_title "Installation Finished. Unmounting the /mnt"
umount -R /mnt
