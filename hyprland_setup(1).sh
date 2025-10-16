#!/bin/bash

# Hyprland Complete Setup Script
# Dla dystrybucji opartych na Arch Linux
# Autor: Skrypt instalacyjny dla programistów

# Wyłączamy set -e, aby skrypt nie przerywał się przy błędach
# set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  Instalacja Hyprland Environment${NC}"
echo -e "${GREEN}========================================${NC}"

# Funkcja do instalacji pakietów z obsługą błędów
install_package() {
    local package=$1
    local manager=${2:-pacman}
    
    if [ "$manager" = "yay" ]; then
        if yay -Q "$package" &> /dev/null; then
            log "$package już zainstalowany"
            return 0
        fi
        log "Instalacja $package..."
        if yay -S --needed --noconfirm "$package" 2>&1 | tee -a /tmp/hyprland_install.log; then
            log "✓ $package zainstalowany"
        else
            warn "✗ Nie udało się zainstalować $package, pomijam..."
        fi
    elif [ "$manager" = "flatpak" ]; then
        log "Instalacja $package przez Flatpak..."
        if flatpak install -y flathub "$package" 2>&1 | tee -a /tmp/hyprland_install.log; then
            log "✓ $package zainstalowany"
        else
            warn "✗ Nie udało się zainstalować $package, pomijam..."
        fi
    else
        if pacman -Q "$package" &> /dev/null; then
            log "$package już zainstalowany"
            return 0
        fi
        log "Instalacja $package..."
        if sudo pacman -S --needed --noconfirm "$package" 2>&1 | tee -a /tmp/hyprland_install.log; then
            log "✓ $package zainstalowany"
        else
            warn "✗ Nie udało się zainstalować $package, pomijam..."
        fi
    fi
}

# Funkcja do logowania
log() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

# Sprawdzenie uprawnień root
if [ "$EUID" -eq 0 ]; then 
    error "Nie uruchamiaj tego skryptu jako root!"
    exit 1
fi

# Aktualizacja systemu
log "Aktualizacja systemu..."
sudo pacman -Syu --noconfirm

# Włączenie multilib i ParallelDownloads w pacman.conf
log "Konfiguracja pacman.conf..."
sudo sed -i 's/#ParallelDownloads = 5/ParallelDownloads = 10/' /etc/pacman.conf
sudo sed -i '/\[multilib\]/,/Include/s/^#//' /etc/pacman.conf
sudo pacman -Sy

# Instalacja yay (AUR helper)
log "Instalacja yay..."
if ! command -v yay &> /dev/null; then
    sudo pacman -S --needed --noconfirm git base-devel
    cd /tmp
    git clone https://aur.archlinux.org/yay.git
    cd yay
    makepkg -si --noconfirm
    cd ~
else
    log "yay już zainstalowane"
fi

# Instalacja Hyprland i zależności
log "Instalacja Hyprland i komponentów..."
HYPR_PACKAGES=(
    hyprland hyprpaper hypridle hyprlock xdg-desktop-portal-hyprland
    qt5-wayland qt6-wayland polkit-kde-agent kitty rofi-wayland
    dunst waybar swaync grim slurp wl-clipboard cliphist
    swaylock-effects swayidle thunar network-manager-applet
    pavucontrol blueman brightnessctl playerctl
)

for pkg in "${HYPR_PACKAGES[@]}"; do
    install_package "$pkg" "yay"
done

# Instalacja narzędzi systemowych
log "Instalacja narzędzi systemowych..."
SYSTEM_TOOLS=(
    timeshift zsh zsh-completions zsh-autosuggestions zsh-syntax-highlighting
    neofetch htop btop ranger fzf ripgrep fd bat eza tmux
    wget curl git github-cli
)

for pkg in "${SYSTEM_TOOLS[@]}"; do
    install_package "$pkg" "pacman"
done

# Instalacja aplikacji
log "Instalacja aplikacji..."
APPS=(
    visual-studio-code-bin obs-studio telegram-desktop
    discord librewolf-bin firefox
)

for pkg in "${APPS[@]}"; do
    install_package "$pkg" "yay"
done

# Instalacja Flatpak
log "Instalacja Flatpak..."
install_package "flatpak" "pacman"
if command -v flatpak &> /dev/null; then
    flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo 2>&1 | tee -a /tmp/hyprland_install.log || warn "Nie udało się dodać repozytorium Flathub"
fi

# Instalacja narzędzi programistycznych - Rust
log "Instalacja Rust i Cargo..."
if ! command -v rustup &> /dev/null; then
    if curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y 2>&1 | tee -a /tmp/hyprland_install.log; then
        source "$HOME/.cargo/env"
        rustup default stable
        rustup component add rust-analyzer rust-src clippy rustfmt
        log "✓ Rust zainstalowany"
    else
        warn "✗ Nie udało się zainstalować Rust"
    fi
else
    log "Rust już zainstalowany"
fi

# Instalacja narzędzi programistycznych - C/C++
log "Instalacja narzędzi C/C++..."
CPP_TOOLS=(gcc clang cmake make gdb valgrind ccls)
for pkg in "${CPP_TOOLS[@]}"; do
    install_package "$pkg" "pacman"
done

# Instalacja narzędzi programistycznych - C#
log "Instalacja .NET SDK..."
install_package "dotnet-sdk" "yay"
install_package "dotnet-runtime" "yay"

# Instalacja narzędzi programistycznych - Python
log "Instalacja Python i narzędzi..."
PYTHON_TOOLS=(
    python python-pip python-virtualenv python-poetry
    ipython jupyter-notebook
)
for pkg in "${PYTHON_TOOLS[@]}"; do
    install_package "$pkg" "pacman"
done

# Instalacja narzędzi programistycznych - Java
log "Instalacja Java..."
install_package "jdk-openjdk" "pacman"

# Instalacja IDE z Flatpak (JetBrains)
log "Instalacja JetBrains IDEs..."
if command -v flatpak &> /dev/null; then
    JETBRAINS_IDES=(
        com.jetbrains.IntelliJ-IDEA-Ultimate
        com.jetbrains.Rider
        com.jetbrains.CLion
        com.jetbrains.PyCharm-Professional
        com.jetbrains.RustRover
    )
    
    for ide in "${JETBRAINS_IDES[@]}"; do
        install_package "$ide" "flatpak"
    done
    
    # Instalacja Eclipse
    log "Instalacja Eclipse..."
    install_package "org.eclipse.Java" "flatpak"
else
    warn "Flatpak nie jest zainstalowany, pomijam instalację IDE"
fi

# Instalacja cava dla widgetu audio
log "Instalacja cava..."
install_package "cava" "pacman"

# Konfiguracja ZSH
log "Konfiguracja ZSH..."
if [ ! -d "$HOME/.oh-my-zsh" ]; then
    if sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended 2>&1 | tee -a /tmp/hyprland_install.log; then
        log "✓ Oh My Zsh zainstalowany"
    else
        warn "✗ Nie udało się zainstalować Oh My Zsh"
    fi
else
    log "Oh My Zsh już zainstalowany"
fi

# Instalacja Powerlevel10k theme
if [ ! -d "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k" ]; then
    git clone --depth=1 https://github.com/romkatv/powerlevel10k.git ${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k
fi

# Konfiguracja .zshrc
cat > "$HOME/.zshrc" << 'EOF'
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="powerlevel10k/powerlevel10k"
plugins=(git rust cargo python docker kubectl npm)
source $ZSH/oh-my-zsh.sh
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
alias ls='eza --icons'
alias ll='eza -la --icons'
alias cat='bat'
export PATH="$HOME/.cargo/bin:$PATH"
EOF

chsh -s $(which zsh)

# Tworzenie struktury katalogów
log "Tworzenie struktury katalogów..."
mkdir -p ~/.config/{hypr,waybar,kitty,rofi,dunst,cava}
mkdir -p ~/Pictures/Wallpapers

# Pobieranie tapety
log "Pobieranie tapety..."
if curl -L "https://raw.githubusercontent.com/archcraft-os/archcraft-wallpapers/main/colors/dark-red.jpg" -o ~/Pictures/Wallpapers/wallpaper.jpg 2>&1 | tee -a /tmp/hyprland_install.log; then
    log "✓ Tapeta pobrana"
else
    warn "✗ Nie udało się pobrać tapety, użyj własnej"
fi

# Konfiguracja Hyprland
log "Tworzenie konfiguracji Hyprland..."
cat > ~/.config/hypr/hyprland.conf << 'EOF'
# Monitor configuration
monitor=,preferred,auto,1

# Autostart
exec-once = waybar
exec-once = hyprpaper
exec-once = dunst
exec-once = /usr/lib/polkit-kde-authentication-agent-1
exec-once = nm-applet --indicator
exec-once = blueman-applet

# Environment variables
env = XCURSOR_SIZE,24
env = QT_QPA_PLATFORMTHEME,qt6ct
env = QT_QPA_PLATFORM,wayland
env = GDK_BACKEND,wayland
env = XDG_CURRENT_DESKTOP,Hyprland
env = XDG_SESSION_TYPE,wayland

# Input configuration
input {
    kb_layout = pl
    follow_mouse = 1
    touchpad {
        natural_scroll = yes
    }
    sensitivity = 0
}

# General settings
general {
    gaps_in = 5
    gaps_out = 10
    border_size = 2
    col.active_border = rgba(ff0000ee) rgba(000000ee) 45deg
    col.inactive_border = rgba(595959aa)
    layout = dwindle
}

# Decoration
decoration {
    rounding = 10
    
    blur {
        enabled = true
        size = 8
        passes = 3
        new_optimizations = on
        xray = false
        ignore_opacity = false
    }
    
    drop_shadow = yes
    shadow_range = 20
    shadow_render_power = 3
    col.shadow = rgba(000000aa)
    
    # Window opacity
    active_opacity = 0.92
    inactive_opacity = 0.75
}

# Animations
animations {
    enabled = yes
    bezier = myBezier, 0.05, 0.9, 0.1, 1.05
    animation = windows, 1, 7, myBezier
    animation = windowsOut, 1, 7, default, popin 80%
    animation = border, 1, 10, default
    animation = borderangle, 1, 8, default
    animation = fade, 1, 7, default
    animation = workspaces, 1, 6, default
}

# Layouts
dwindle {
    pseudotile = yes
    preserve_split = yes
}

master {
    new_status = master
}

# Window rules
windowrule = opacity 0.92 0.75,^(.*)$
windowrulev2 = opacity 0.95 0.80,class:^(kitty)$
windowrulev2 = opacity 0.95 0.80,class:^(Code)$
windowrulev2 = opacity 1.0 0.90,class:^(jetbrains-.*)$

# Keybindings
$mainMod = SUPER

# Podstawowe
bind = $mainMod, RETURN, exec, kitty
bind = $mainMod, Q, killactive, 
bind = $mainMod, M, exit, 
bind = $mainMod, V, togglefloating, 
bind = $mainMod, D, exec, rofi -show drun
bind = $mainMod, P, pseudo,
bind = $mainMod, J, togglesplit,
bind = $mainMod, F, fullscreen,

# Aplikacje - skróty klawiszowe
bind = $mainMod, B, exec, librewolf # Przeglądarka LibreWolf
bind = $mainMod SHIFT, B, exec, firefox # Firefox jako alternatywa
bind = $mainMod, E, exec, thunar # Menedżer plików
bind = $mainMod, C, exec, code # Visual Studio Code
bind = $mainMod, T, exec, telegram-desktop # Telegram
bind = $mainMod SHIFT, D, exec, discord # Discord
bind = $mainMod, O, exec, obs # OBS Studio
bind = $mainMod SHIFT, T, exec, timeshift-gtk # Timeshift
bind = $mainMod SHIFT, S, exec, grim -g "$(slurp)" - | wl-copy # Screenshot do schowka

# IDE JetBrains (Flatpak)
bind = $mainMod, I, exec, flatpak run com.jetbrains.IntelliJ-IDEA-Ultimate # IntelliJ IDEA
bind = $mainMod SHIFT, R, exec, flatpak run com.jetbrains.Rider # Rider (C#)
bind = $mainMod SHIFT, C, exec, flatpak run com.jetbrains.CLion # CLion (C/C++)
bind = $mainMod SHIFT, P, exec, flatpak run com.jetbrains.PyCharm-Professional # PyCharm
bind = $mainMod, R, exec, flatpak run com.jetbrains.RustRover # RustRover (Rust)
bind = $mainMod SHIFT, E, exec, flatpak run org.eclipse.Java # Eclipse (Java)

# Narzędzia systemowe
bind = $mainMod, H, exec, kitty -e htop # Monitor procesów htop
bind = $mainMod SHIFT, H, exec, kitty -e btop # Monitor procesów btop
bind = $mainMod, N, exec, kitty -e ranger # Ranger (menedżer plików w terminalu)
bind = $mainMod SHIFT, N, exec, kitty -e neofetch # Neofetch

# Move focus with mainMod + arrow keys
bind = $mainMod, left, movefocus, l
bind = $mainMod, right, movefocus, r
bind = $mainMod, up, movefocus, u
bind = $mainMod, down, movefocus, d

# Switch workspaces with mainMod + [0-9]
bind = $mainMod, 1, workspace, 1
bind = $mainMod, 2, workspace, 2
bind = $mainMod, 3, workspace, 3
bind = $mainMod, 4, workspace, 4
bind = $mainMod, 5, workspace, 5
bind = $mainMod, 6, workspace, 6
bind = $mainMod, 7, workspace, 7
bind = $mainMod, 8, workspace, 8
bind = $mainMod, 9, workspace, 9
bind = $mainMod, 0, workspace, 10

# Move active window to a workspace with mainMod + SHIFT + [0-9]
bind = $mainMod SHIFT, 1, movetoworkspace, 1
bind = $mainMod SHIFT, 2, movetoworkspace, 2
bind = $mainMod SHIFT, 3, movetoworkspace, 3
bind = $mainMod SHIFT, 4, movetoworkspace, 4
bind = $mainMod SHIFT, 5, movetoworkspace, 5
bind = $mainMod SHIFT, 6, movetoworkspace, 6
bind = $mainMod SHIFT, 7, movetoworkspace, 7
bind = $mainMod SHIFT, 8, movetoworkspace, 8
bind = $mainMod SHIFT, 9, movetoworkspace, 9
bind = $mainMod SHIFT, 0, movetoworkspace, 10

# Screenshot
bind = , Print, exec, grim -g "$(slurp)" - | wl-copy
bind = SHIFT, Print, exec, grim ~/Pictures/screenshot-$(date +%Y%m%d-%H%M%S).png

# Media keys
bind = , XF86AudioRaiseVolume, exec, wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+
bind = , XF86AudioLowerVolume, exec, wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-
bind = , XF86AudioMute, exec, wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
bind = , XF86AudioPlay, exec, playerctl play-pause
bind = , XF86AudioNext, exec, playerctl next
bind = , XF86AudioPrev, exec, playerctl previous

# Brightness
bind = , XF86MonBrightnessUp, exec, brightnessctl set 10%+
bind = , XF86MonBrightnessDown, exec, brightnessctl set 10%-

# Move/resize windows with mainMod + LMB/RMB and dragging
bindm = $mainMod, mouse:272, movewindow
bindm = $mainMod, mouse:273, resizewindow
EOF

# Konfiguracja hyprpaper
cat > ~/.config/hypr/hyprpaper.conf << EOF
preload = ~/Pictures/Wallpapers/wallpaper.jpg
wallpaper = ,~/Pictures/Wallpapers/wallpaper.jpg
EOF

# Konfiguracja Waybar
log "Tworzenie konfiguracji Waybar..."
cat > ~/.config/waybar/config << 'EOF'
{
    "layer": "top",
    "position": "top",
    "height": 35,
    "spacing": 4,
    "modules-left": ["custom/clock-widget", "hyprland/workspaces"],
    "modules-center": ["hyprland/window"],
    "modules-right": ["pulseaudio", "network", "cpu", "memory", "battery", "clock", "tray"],
    
    "hyprland/workspaces": {
        "disable-scroll": false,
        "all-outputs": true,
        "format": "{icon}",
        "format-icons": {
            "1": "1",
            "2": "2",
            "3": "3",
            "4": "4",
            "5": "5",
            "urgent": "",
            "focused": "",
            "default": ""
        }
    },
    
    "custom/clock-widget": {
        "format": "🕐",
        "on-click": "kitty -e 'tty-clock -c -C 1'",
        "tooltip": false
    },
    
    "clock": {
        "timezone": "Europe/Warsaw",
        "tooltip-format": "<big>{:%Y %B}</big>\n<tt><small>{calendar}</small></tt>",
        "format": "{:%H:%M:%S}",
        "interval": 1,
        "format-alt": "{:%Y-%m-%d}"
    },
    
    "cpu": {
        "format": "CPU {usage}%",
        "tooltip": false
    },
    
    "memory": {
        "format": "RAM {}%"
    },
    
    "battery": {
        "states": {
            "warning": 30,
            "critical": 15
        },
        "format": "{capacity}% {icon}",
        "format-charging": "{capacity}% ",
        "format-plugged": "{capacity}% ",
        "format-alt": "{time} {icon}",
        "format-icons": ["", "", "", "", ""]
    },
    
    "network": {
        "format-wifi": "{essid} ",
        "format-ethernet": "{ipaddr}/{cidr} ",
        "tooltip-format": "{ifname} via {gwaddr} ",
        "format-linked": "{ifname} (No IP) ",
        "format-disconnected": "Disconnected ⚠",
        "format-alt": "{ifname}: {ipaddr}/{cidr}"
    },
    
    "pulseaudio": {
        "format": "{volume}% {icon}",
        "format-bluetooth": "{volume}% {icon}",
        "format-bluetooth-muted": " {icon}",
        "format-muted": "",
        "format-icons": {
            "headphone": "",
            "hands-free": "",
            "headset": "",
            "phone": "",
            "portable": "",
            "car": "",
            "default": ["", "", ""]
        },
        "on-click": "pavucontrol"
    },
    
    "tray": {
        "spacing": 10
    }
}
EOF

cat > ~/.config/waybar/style.css << 'EOF'
* {
    border: none;
    border-radius: 0;
    font-family: "JetBrainsMono Nerd Font", monospace;
    font-size: 13px;
    min-height: 0;
}

window#waybar {
    background: rgba(20, 20, 20, 0.7);
    color: #ffffff;
}

#workspaces button {
    padding: 0 8px;
    background: transparent;
    color: #ffffff;
    border-bottom: 2px solid transparent;
}

#workspaces button.active {
    background: rgba(255, 0, 0, 0.3);
    border-bottom: 2px solid #ff0000;
}

#workspaces button.urgent {
    background: rgba(255, 0, 0, 0.5);
}

#workspaces button:hover {
    background: rgba(255, 255, 255, 0.1);
}

#clock,
#battery,
#cpu,
#memory,
#network,
#pulseaudio,
#tray,
#custom-clock-widget,
#window {
    padding: 0 10px;
    color: #ffffff;
}

#clock {
    color: #ff0000;
    font-weight: bold;
}

#battery.charging {
    color: #00ff00;
}

#battery.warning:not(.charging) {
    color: #ffaa00;
}

#battery.critical:not(.charging) {
    color: #ff0000;
    animation: blink 1s linear infinite;
}

@keyframes blink {
    to {
        background-color: rgba(255, 0, 0, 0.3);
    }
}

#cpu {
    color: #ff6666;
}

#memory {
    color: #ff9999;
}

#network {
    color: #ffcccc;
}

#pulseaudio {
    color: #ff4444;
}

#custom-clock-widget {
    font-size: 16px;
}
EOF

# Konfiguracja Kitty
cat > ~/.config/kitty/kitty.conf << 'EOF'
font_family      JetBrainsMono Nerd Font
font_size 11.0
background_opacity 0.85
background #000000
foreground #ffffff
cursor #ff0000
selection_background #ff0000
selection_foreground #000000
EOF

# Konfiguracja Rofi
cat > ~/.config/rofi/config.rasi << 'EOF'
configuration {
    modi: "drun,run,window";
    show-icons: true;
    terminal: "kitty";
    drun-display-format: "{name}";
    display-drun: "Apps";
    display-run: "Run";
    display-window: "Window";
}

@theme "/usr/share/rofi/themes/Arc-Dark.rasi"
EOF

# Konfiguracja CAVA
cat > ~/.config/cava/config << 'EOF'
[general]
framerate = 60
bars = 50

[color]
gradient = 1
gradient_count = 2
gradient_color_1 = '#ff0000'
gradient_color_2 = '#000000'
EOF

# Instalacja fontów
log "Instalacja fontów..."
FONTS=(
    ttf-jetbrains-mono-nerd noto-fonts
    noto-fonts-emoji ttf-font-awesome
)
for pkg in "${FONTS[@]}"; do
    install_package "$pkg" "pacman"
done

# Włączenie usług systemowych
log "Włączanie usług systemowych..."
sudo systemctl enable NetworkManager 2>&1 | tee -a /tmp/hyprland_install.log || warn "Nie udało się włączyć NetworkManager"
sudo systemctl enable bluetooth 2>&1 | tee -a /tmp/hyprland_install.log || warn "Nie udało się włączyć bluetooth"

# Tworzenie skryptu do wyboru widgetu
cat > ~/toggle-widget.sh << 'EOF'
#!/bin/bash
if pgrep -x "tty-clock" > /dev/null; then
    pkill tty-clock
    kitty --class floating-cava -e cava &
else
    pkill cava
    kitty --class floating-clock -e tty-clock -c -C 1 &
fi
EOF
chmod +x ~/toggle-widget.sh

# Instalacja tty-clock
install_package "tty-clock" "yay"

log "========================================="
log "Instalacja zakończona!"
log "========================================="
echo ""
log "Log instalacji zapisany w: /tmp/hyprland_install.log"
echo ""
warn "Uwagi:"
echo "1. Przeloguj się lub uruchom: exec Hyprland"
echo "2. Aby przełączyć widget (zegar/cava), uruchom: ~/toggle-widget.sh"
echo "3. JetBrains IDEs wymagają aktywacji licencji przy pierwszym uruchomieniu"
echo "4. Tapetę możesz zmienić w: ~/Pictures/Wallpapers/"
echo "5. Konfiguracja Hyprland: ~/.config/hypr/hyprland.conf"
echo "6. Timeshift skonfiguruj ręcznie: sudo timeshift-gtk"
echo ""
log "Aby uruchomić Hyprland, zaloguj się ponownie i wybierz Hyprland z menu logowania"
log "lub uruchom: Hyprland"
echo ""
echo -e "${GREEN}Miłego kodowania!${NC}"
EOF
