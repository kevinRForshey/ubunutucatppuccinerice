#!/usr/bin/env bash
set -euo pipefail

echo "🚀 === PRODUCTION-GRADE UBUNTU RICE ==="

# -------------------------
# Helpers
# -------------------------
log() { echo -e "\033[1;32m[INFO]\033[0m $1"; }
warn() { echo -e "\033[1;33m[WARN]\033[0m $1"; }

# -------------------------
# 1. SYSTEM HEALTH CHECK
# -------------------------
log "Checking system health..."

sudo dpkg --configure -a || true
sudo apt update -y
sudo apt --fix-broken install -y || true

# Prevent holds from breaking installs
if dpkg --get-selections | grep -q hold; then
  warn "Held packages detected — review with: dpkg --get-selections | grep hold"
fi

# -------------------------
# 2. BASE PACKAGES
# -------------------------
log "Installing base system packages..."

sudo apt install -y \
  curl wget git unzip build-essential \
  jq \
  cowsay fortune \
  vim neovim \
  python3-full python3-pip python3-venv \
  fonts-firacode \
  gnome-shell-extensions

# -------------------------
# 3. NODE (CLEAN STRATEGY)
# -------------------------
log "Installing Node.js (clean NodeSource)..."

sudo apt remove -y nodejs npm || true
sudo apt purge -y nodejs npm || true
sudo apt autoremove -y || true

curl -fsSL https://deb.nodesource.com/setup_lts.x | sudo -E bash -
sudo apt install -y nodejs

# Verify no conflicts
if dpkg -l | grep -q "nodejs.*npm"; then
  warn "Node/NPM conflict detected — aborting"
  exit 1
fi

# -------------------------
# 4. DOTNET SDK
# -------------------------
log "Installing .NET SDK..."

if ! command -v dotnet &>/dev/null; then
  wget https://packages.microsoft.com/config/ubuntu/$(lsb_release -rs)/packages-microsoft-prod.deb -O /tmp/msprod.deb
  sudo dpkg -i /tmp/msprod.deb
  rm /tmp/msprod.deb

  sudo apt update -y
  sudo apt install -y dotnet-sdk-8.0
fi

# -------------------------
# 5. PYTHON (PEP 668 SAFE)
# -------------------------
log "Ensuring Python tooling..."

python3 -m pip install --user --upgrade pip || true
python3 -m pip install --user pipx || true
python3 -m pipx ensurepath || true

# -------------------------
# 6. FASTFETCH (ROBUST)
# -------------------------
log "Installing fastfetch..."

if ! command -v fastfetch &>/dev/null; then
  sudo apt install -y fastfetch || true

  if ! command -v fastfetch &>/dev/null; then
    log "Using GitHub fallback for fastfetch..."

    URL=$(curl -s https://api.github.com/repos/fastfetch-cli/fastfetch/releases/latest \
      | grep browser_download_url \
      | grep x86_64-linux-gnu.tar.gz \
      | cut -d '"' -f 4)

    cd /tmp
    wget -q "$URL" -O fastfetch.tar.gz
    tar -xzf fastfetch.tar.gz
    sudo mv fastfetch-*/fastfetch /usr/local/bin/
    rm -rf fastfetch*
  fi
fi

# -------------------------
# 7. LSD
# -------------------------
log "Installing LSD..."

sudo apt install -y lsd || {
  warn "LSD not available via apt, installing manually..."

  URL=$(curl -s https://api.github.com/repos/lsd-rs/lsd/releases/latest \
    | grep browser_download_url \
    | grep x86_64-linux-gnu.tar.gz \
    | cut -d '"' -f 4)

  cd /tmp
  wget -q "$URL" -O lsd.tar.gz
  tar -xzf lsd.tar.gz
  sudo mv lsd-*/lsd /usr/local/bin/
  rm -rf lsd*
}

# -------------------------
# 8. NERD FONT
# -------------------------
log "Installing JetBrains Nerd Font..."

FONT_DIR="$HOME/.local/share/fonts"
mkdir -p "$FONT_DIR"

cd /tmp
curl -fsLo JetBrainsMono.zip \
  https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip

unzip -o JetBrainsMono.zip -d "$FONT_DIR"
fc-cache -fv
rm JetBrainsMono.zip

# -------------------------
# 9. VIM (Pathogen + Dev Ready)
# -------------------------
log "Configuring Vim..."

mkdir -p ~/.vim/autoload ~/.vim/bundle

curl -fsSL https://tpo.pe/pathogen.vim \
  -o ~/.vim/autoload/pathogen.vim

cat > ~/.vimrc <<'EOF'
execute pathogen#infect()
syntax on
filetype plugin indent on

set number
set tabstop=4
set shiftwidth=4
set expandtab
set clipboard=unnamedplus

set cursorline
set showcmd
set wildmenu
set ignorecase
set smartcase
set autoindent
set smartindent

set termguicolors
set background=dark
EOF

# -------------------------
# 10. BASH CONFIG (SAFE + IDENTITY)
# -------------------------
log "Configuring shell environment..."

if ! grep -q "ELITE RICE" ~/.bashrc; then
cat <<'EOF' >> ~/.bashrc

# =========================
# ELITE RICE START
# =========================

# LSD aliases
if command -v lsd &>/dev/null; then
  alias ls='lsd'
  alias ll='lsd -l'
  alias la='lsd -la'
  alias lt='lsd --tree'
fi

# Fastfetch MOTD
if command -v fastfetch &>/dev/null; then
  fastfetch
fi

# Chuck Norris API MOTD
if command -v cowsay &>/dev/null && command -v curl &>/dev/null && command -v jq &>/dev/null; then
  echo
  JOKE=$(curl -s --max-time 2 https://api.chucknorris.io/jokes/random | jq -r '.value' 2>/dev/null || echo "")

  if [ -n "$JOKE" ]; then
    echo "$JOKE" | cowsay
  else
    cowsay "Chuck Norris is taking a break."
  fi
  echo
fi

# =========================
# ELITE RICE END
# =========================

EOF
fi

# -------------------------
# 11. CLEANUP
# -------------------------
log "Final cleanup..."

sudo apt autoremove -y
sudo apt clean

# -------------------------
# 12. VALIDATION
# -------------------------
log "Validating installation..."

command -v node >/dev/null && node -v || warn "Node missing"
command -v fastfetch >/dev/null && fastfetch --version || warn "Fastfetch missing"
command -v lsd >/dev/null && lsd --version || warn "LSD missing"
command -v dotnet >/dev/null && dotnet --version || warn ".NET missing"

echo ""
log "✅ === ELITE SETUP COMPLETE ==="
log "👉 Restart terminal to apply everything"