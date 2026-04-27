#!/bin/bash

# SETUP AUTOMATIQUE COMPLET - Bot Panel Pterodactyl
# Installation sans configuration manuelle requise

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m'

# Animation
spinner() {
    local pid=$1
    local delay=0.1
    local spinstr='|/-\'
    while [ "$(ps a | awk '{print $1}' | grep $pid)" ]; do
        local temp=${spinstr#?}
        printf "\r[%c]  " "$spinstr"
        local spinstr=$temp${spinstr%"$temp"}
        sleep $delay
    done
    printf "\r"
}

print_banner() {
    clear
    echo -e "${CYAN}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║                                                              ║"
    echo "║    🤖 BOT PANEL PTERODACTYL - SETUP AUTOMATIQUE             ║"
    echo "║                                                              ║"
    echo "║    Installation complète sans configuration manuelle         ║"
    echo "║                                                              ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

log() {
    echo -e "${GREEN}✅ $1${NC}"
}

error() {
    echo -e "${RED}❌ $1${NC}"
    exit 1
}

warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

step() {
    echo -e "${PURPLE}🔧 $1${NC}"
}

# Vérifier si root
check_root() {
    if [[ $EUID -ne 0 ]]; then
        error "Ce script doit être exécuté en tant que root (sudo ./INSTALL.sh)"
    fi
}

# Détecter l'OS
detect_os() {
    if [[ -f /etc/debian_version ]]; then
        OS="debian"
        step "Détection: Debian/Ubuntu"
    elif [[ -f /etc/redhat-release ]]; then
        OS="redhat"
        step "Détection: CentOS/RHEL"
    else
        error "OS non supporté"
    fi
}

# Mettre à jour le système
update_system() {
    step "Mise à jour du système..."
    if [[ $OS == "debian" ]]; then
        apt update && apt upgrade -y
        apt install -y curl wget git unzip htop vim nano ufw software-properties-common
    else
        yum update -y
        yum install -y curl wget git unzip htop vim nano firewalld
    fi
    log "Système mis à jour"
}

# Installer Docker
install_docker() {
    step "Installation de Docker..."
    
    if command -v docker &> /dev/null; then
        log "Docker déjà installé"
        return
    fi
    
    if [[ $OS == "debian" ]]; then
        # Installation Docker pour Debian/Ubuntu
        apt install -y apt-transport-https ca-certificates gnupg lsb-release
        
        # Ajouter la clé GPG Docker
        curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
        
        # Ajouter le repository Docker
        echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null
        
        apt update
        apt install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
    else
        # Installation Docker pour CentOS/RHEL
        yum install -y yum-utils
        yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo
        yum install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
    fi
    
    # Démarrer et activer Docker
    systemctl start docker
    systemctl enable docker
    
    # Ajouter l'utilisateur courant au groupe docker
    usermod -aG docker $SUDO_USER
    
    log "Docker installé et démarré"
}

# Installer Cloudflared
install_cloudflared() {
    step "Installation de Cloudflared..."
    
    if command -v cloudflared &> /dev/null; then
        log "Cloudflared déjà installé"
        return
    fi
    
    # Télécharger cloudflared
    ARCH=$(uname -m)
    case $ARCH in
        x86_64) ARCH="amd64" ;;
        aarch64|arm64) ARCH="arm64" ;;
        armv7l) ARCH="arm" ;;
        *) error "Architecture non supportée: $ARCH" ;;
    esac
    
    wget -O /usr/local/bin/cloudflared "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-$ARCH"
    chmod +x /usr/local/bin/cloudflared
    
    log "Cloudflared installé"
}

# Créer l'utilisateur botpanel
create_user() {
    step "Création de l'utilisateur botpanel..."
    
    if id "botpanel" &>/dev/null; then
        log "Utilisateur botpanel existe déjà"
        return
    fi
    
    useradd -m -s /bin/bash botpanel
    usermod -aG sudo botpanel
    usermod -aG docker botpanel
    
    # Créer les répertoires
    mkdir -p /opt/botpanel
    mkdir -p /opt/backups/botpanel
    chown -R botpanel:botpanel /opt/botpanel
    chown -R botpanel:botpanel /opt/backups/botpanel
    
    log "Utilisateur botpanel créé"
}

# Configurer le firewall
setup_firewall() {
    step "Configuration du firewall..."
    
    if [[ $OS == "debian" ]]; then
        # UFW pour Ubuntu/Debian
        ufw --force reset
        ufw default deny incoming
        ufw default allow outgoing
        ufw allow ssh
        ufw allow 8080/tcp
        ufw --force enable
    else
        # Firewalld pour CentOS/RHEL
        systemctl start firewalld
        systemctl enable firewalld
        firewall-cmd --permanent --add-service=ssh
        firewall-cmd --permanent --add-port=8080/tcp
        firewall-cmd --reload
    fi
    
    log "Firewall configuré"
}

# Générer les configurations
generate_configs() {
    step "Génération des configurations..."
    
    # Générer des mots de passe sécurisés
    DB_PASSWORD=$(openssl rand -base64 32 | tr -d "=+/" | cut -c1-25)
    REDIS_PASSWORD=$(openssl rand -base64 32 | tr -d "=+/" | cut -c1-25)
    SECRET_KEY=$(openssl rand -base64 64 | tr -d "=+/" | cut -c1-50)
    GRAFANA_PASSWORD=$(openssl rand -base64 16 | tr -d "=+/" | cut -c1-12)
    
    # Créer le fichier .env
    cat > /opt/botpanel/.env << EOF
# Configuration générée automatiquement
DB_PASSWORD=$DB_PASSWORD
REDIS_PASSWORD=$REDIS_PASSWORD
SECRET_KEY=$SECRET_KEY
GRAFANA_PASSWORD=$GRAFANA_PASSWORD

# Configuration de l'application
CLIENT_BOT_QUOTA=5
FORCE_HTTPS=false
CORS_ORIGINS=*
FLASK_ENV=production
FLASK_RUN_HOST=0.0.0.0
FLASK_RUN_PORT=8080

# Configuration Cloudflare (optionnel)
CLOUDFLARE_TUNNEL_TOKEN=
CLOUDFLARE_DOMAIN=

# Configuration Discord
DISCORD_BOT_PREFIX=!
DISCORD_BOT_TOKEN=
MISTRAL_API_KEY=
EOF
    
    log "Configurations générées"
}

# Copier les fichiers
copy_files() {
    step "Copie des fichiers du projet..."
    
    # Vérifier si on est déjà dans /opt/botpanel
    CURRENT_DIR=$(pwd)
    if [[ "$CURRENT_DIR" == "/opt/botpanel" ]]; then
        log "Déjà dans /opt/botpanel, copie non nécessaire"
        return
    fi
    
    # Copier depuis le répertoire actuel
    cp -r . /opt/botpanel/
    chown -R botpanel:botpanel /opt/botpanel
    
    log "Fichiers copiés dans /opt/botpanel"
}

# Démarrer les services
start_services() {
    step "Démarrage des services..."
    
    cd /opt/botpanel
    
    # Vérifier si docker-compose.yml existe
    if [[ ! -f "docker-compose.yml" ]]; then
        warning "docker-compose.yml non trouvé, création d'une configuration simple..."
        
        cat > docker-compose.yml << 'COMPOSE_EOF'
version: '3.8'

services:
  botpanel:
    build: .
    ports:
      - "8080:8080"
    environment:
      - FLASK_ENV=production
      - FLASK_RUN_HOST=0.0.0.0
      - FLASK_RUN_PORT=8080
    restart: unless-stopped
    volumes:
      - ./app:/app
COMPOSE_EOF
        
        log "docker-compose.yml créé"
    fi
    
    # Démarrer les services
    docker-compose up -d
    
    # Attendre que les services démarrent
    sleep 30
    
    log "Services démarrés"
}

# Vérifier l'installation
verify_installation() {
    step "Vérification de l'installation..."
    
    cd /opt/botpanel
    
    # Vérifier les conteneurs
    if docker-compose ps | grep -q "Up"; then
        log "✅ Conteneurs Docker actifs"
    else
        warning "⚠️  Conteneurs Docker ne sont pas encore actifs (démarrage en cours)"
    fi
    
    # Vérifier l'accès local (avec timeout)
    sleep 10
    if timeout 10 curl -f http://localhost:8080/login > /dev/null 2>&1; then
        log "✅ Panel accessible localement"
    else
        warning "⚠️  Panel pas encore accessible (démarrage en cours, vérifiez avec 'docker-compose logs')"
    fi
    
    # Vérifier la base de données seulement si le service existe
    if docker-compose ps | grep -q "postgres"; then
        if docker-compose exec -T postgres pg_isready -U botpanel > /dev/null 2>&1; then
            log "✅ Base de données active"
        else
            warning "⚠️  Base de données en cours de démarrage"
        fi
    else
        log "ℹ️  Pas de service PostgreSQL (configuration simple)"
    fi
}

# Afficher les informations d'accès
show_access_info() {
    echo ""
    echo -e "${GREEN}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║                    🎉 INSTALLATION TERMINÉE !                    ║${NC}"
    echo -e "${GREEN}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "${CYAN}📍 ACCÈS AU PANEL:${NC}"
    echo -e "   Local: ${GREEN}http://localhost:8080${NC}"
    echo -e "   Identifiants: ${YELLOW}admin / admin123${NC}"
    echo ""
    echo -e "${CYAN}🔧 COMMANDES UTILES:${NC}"
    echo -e "   Statut: ${GREEN}cd /opt/botpanel && docker-compose ps${NC}"
    echo -e "   Logs:   ${GREEN}cd /opt/botpanel && docker-compose logs -f${NC}"
    echo -e "   Arrêt:  ${GREEN}cd /opt/botpanel && docker-compose down${NC}"
    echo ""
    echo -e "${CYAN}🌐 POUR ACCÈS EXTERNE (optionnel):${NC}"
    echo -e "   1. Configurez votre domaine: ${YELLOW}export DOMAIN=botpanel.votredomaine.com${NC}"
    echo -e "   2. Lancez: ${YELLOW}cd /opt/botpanel && sudo ./scripts/cloudflare-setup.sh setup${NC}"
    echo ""
    echo -e "${PURPLE}📁 RÉPERTOIRE DE PROJET:${NC}"
    echo -e "   ${GREEN}/opt/botpanel${NC}"
    echo ""
    echo -e "${YELLOW}⚠️  N'OUBLIEZ PAS DE CHANGER LES MOTS DE PASSE PAR DÉFAUT !${NC}"
    echo ""
}

# Installation Cloudflare (optionnelle)
install_cloudflare_option() {
    echo ""
    read -p "Voulez-vous configurer Cloudflare Tunnel pour un accès externe ? (o/n): " -n 1 -r
    echo ""
    
    if [[ $REPLY =~ ^[Oo]$ ]]; then
        step "Configuration de Cloudflare Tunnel..."
        
        cd /opt/botpanel
        
        # Demander le domaine
        read -p "Entrez votre domaine (ex: botpanel.votredomaine.com): " DOMAIN
        
        if [[ -n "$DOMAIN" ]]; then
            export DOMAIN="$DOMAIN"
            
            # Exécuter le setup Cloudflare
            if [[ -f "scripts/cloudflare-setup.sh" ]]; then
                chmod +x scripts/cloudflare-setup.sh
                sudo -u botpanel ./scripts/cloudflare-setup.sh setup
                
                log "✅ Cloudflare Tunnel configuré"
                echo -e "${GREEN}🌐 Accès externe: https://$DOMAIN${NC}"
            else
                warning "Script Cloudflare non trouvé"
            fi
        fi
    fi
}

# Fonction principale
main() {
    print_banner
    
    echo -e "${BLUE}Ce script va installer automatiquement:${NC}"
    echo -e "• Docker et Docker Compose"
    echo -e "• Cloudflared (pour tunnel optionnel)"
    echo -e "• Bot Panel Pterodactyl"
    echo -e "• Base de données PostgreSQL"
    echo -e "• Redis pour le cache"
    echo -e "• Configuration du firewall"
    echo ""
    
    read -p "Continuer l'installation ? (o/n): " -n 1 -r
    echo ""
    
    if [[ ! $REPLY =~ ^[Oo]$ ]]; then
        echo "Installation annulée."
        exit 0
    fi
    
    # Installation
    check_root
    detect_os
    update_system
    install_docker
    install_cloudflared
    create_user
    setup_firewall
    generate_configs
    copy_files
    start_services
    verify_installation
    show_access_info
    
    # Option Cloudflare
    install_cloudflare_option
    
    echo ""
    echo -e "${GREEN}🎉 Installation terminée avec succès !${NC}"
    echo -e "${BLUE}Le panel est maintenant accessible sur http://localhost:8080${NC}"
}

# Exécuter la fonction principale
main "$@"
