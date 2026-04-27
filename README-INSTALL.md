# 🚀 INSTALLATION AUTOMATIQUE - Bot Panel Pterodactyl

## 🎯 Installation en 1 SEULE COMMANDE !

```bash
sudo ./INSTALL.sh
```

C'est tout ! 🎉 Le script s'occupe de tout automatiquement.

---

## 📋 Ce que le script installe automatiquement :

✅ **Docker & Docker Compose**  
✅ **Cloudflared** (pour tunnel optionnel)  
✅ **Bot Panel Pterodactyl**  
✅ **PostgreSQL** (base de données)  
✅ **Redis** (cache)  
✅ **Firewall** configuré  
✅ **Utilisateur dédié** (botpanel)  
✅ **Configurations générées**  
✅ **Services démarrés**  

---

## 🌐 Accès après installation :

### Local (immédiat) :
- **URL** : `http://localhost:8080`
- **Identifiants** : `admin` / `admin123`

### Externe (optionnel) :
Pendant l'installation, le script vous demandera si vous voulez configurer Cloudflare Tunnel.

---

## 🔧 Commandes utiles après installation :

```bash
# Voir le statut
cd /opt/botpanel && docker-compose ps

# Voir les logs
cd /opt/botpanel && docker-compose logs -f

# Redémarrer
cd /opt/botpanel && docker-compose restart

# Arrêter
cd /opt/botpanel && docker-compose down
```

---

## 📁 Répertoires importants :

- **Projet** : `/opt/botpanel`
- **Backups** : `/opt/backups/botpanel`
- **Logs** : `/opt/botpanel/logs`

---

## 🛠️ Si quelque chose ne fonctionne pas :

### Docker ne démarre pas ?
```bash
sudo systemctl restart docker
sudo systemctl status docker
```

### Panel inaccessible ?
```bash
cd /opt/botpanel
docker-compose logs botpanel
```

### Ports bloqués ?
```bash
sudo ufw allow 8080/tcp
# Ou
sudo firewall-cmd --add-port=8080/tcp --permanent
```

---

## 🔄 Mise à jour :

```bash
cd /opt/botpanel
git pull
docker-compose down
docker-compose up -d --build
```

---

## 🌟 Fonctionnalités disponibles :

- 🤖 **Hébergement bots Discord** (templates inclus)
- 📊 **Monitoring temps réel** 
- 🔒 **Sécurité intégrée**
- 🎨 **Interface Pterodactyl**
- 📱 **Responsive design**
- 🚀 **Performance optimisée**

---

## ❓ Questions fréquentes :

**Q: J'ai besoin de configurer quelque chose ?**  
A: Non ! Le script fait tout automatiquement.

**Q: Puis-je utiliser mon domaine ?**  
A: Oui, le script vous proposera Cloudflare Tunnel.

**Q: Quels sont les prérequis ?**  
A: Juste un VPS avec Ubuntu/Debian et accès root.

**Q: Comment changer les mots de passe ?**  
A: Éditez `/opt/botpanel/.env` après installation.

---

## 🎉 C'est vraiment aussi simple que ça !

```bash
sudo ./INSTALL.sh
```

Et voilà ! Votre Bot Panel Pterodactyl est prêt ! 🚀
