# Palworld Self-Hosted Server

Portable Docker setup for a Palworld dedicated server with an existing save file baked in.

---

## Prerequisites

Install Docker and Docker Compose on the target Linux machine:

```bash
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER
newgrp docker
```

---

## First-Time Setup

### 1. Transfer files to your Linux host

From your Mac, copy this entire directory to the server:

```bash
scp -r /Users/nolan/palworld_server user@YOUR_SERVER_IP:~/palworld_server
```

Or use rsync (faster for large saves):

```bash
rsync -avz --progress /Users/nolan/palworld_server/ user@YOUR_SERVER_IP:~/palworld_server/
```

### 2. SSH into your server

```bash
ssh user@YOUR_SERVER_IP
cd ~/palworld_server
```

### 3. Configure the server

Edit `docker-compose.yml` and set these at minimum:

```bash
nano docker-compose.yml
```

- `SERVER_NAME` — the name players will see in the server list
- `SERVER_PASSWORD` — leave empty for a public server
- `ADMIN_PASSWORD` — change this from the default

### 4. Open firewall ports

```bash
# UFW (Ubuntu/Debian)
sudo ufw allow 8211/udp
sudo ufw allow 25575/udp
sudo ufw reload

# firewalld (Fedora/RHEL/CentOS)
sudo firewall-cmd --permanent --add-port=8211/udp
sudo firewall-cmd --permanent --add-port=25575/udp
sudo firewall-cmd --reload
```

If your server is behind a router, also forward **UDP 8211** to the host machine in your router settings.

### 5. Build and start the server

```bash
docker compose up --build -d
```

The first run downloads the Palworld dedicated server via SteamCMD (~5–10 GB). This takes a few minutes depending on your connection. Watch progress with:

```bash
docker compose logs -f
```

The server is ready when you see `Server is ready` in the logs. Press `Ctrl+C` to stop following logs (the server keeps running).

---

## Daily Operations

### Start the server
```bash
docker compose up -d
```

### Stop the server
```bash
docker compose down
```

### Restart the server
```bash
docker compose restart
```

### View live logs
```bash
docker compose logs -f
```

### Check server status
```bash
docker compose ps
```

---

## Keeping the Server Live (Auto-Restart)

The `restart: unless-stopped` policy in `docker-compose.yml` means Docker will automatically restart the container if it crashes or if the host reboots — as long as Docker itself starts on boot.

### Enable Docker to start on boot

```bash
sudo systemctl enable docker
sudo systemctl start docker
```

Verify it's enabled:

```bash
sudo systemctl is-enabled docker
# should print: enabled
```

That's all that's needed. Once you've run `docker compose up -d`, the server will come back automatically after any reboot.

### Verify auto-restart is working

```bash
# Simulate a reboot
sudo reboot

# After the machine comes back up, check the container is running
docker compose -f ~/palworld_server/docker-compose.yml ps
```

---

## Updating the Server

When a new Palworld server version is released, pull the latest base image and rebuild:

```bash
docker compose pull
docker compose up --build -d
```

---

## Backups

Saves are stored in a Docker named volume (`palworld-saves`). To back them up:

```bash
# Export saves to a tar archive on the host
docker run --rm \
  -v palworld-saves:/data \
  -v $(pwd):/backup \
  alpine tar czf /backup/palworld-backup-$(date +%Y%m%d-%H%M%S).tar.gz -C /data .
```

To restore from a backup:

```bash
# Stop the server first
docker compose down

# Clear the volume and restore
docker run --rm \
  -v palworld-saves:/data \
  -v $(pwd):/backup \
  alpine sh -c "rm -rf /data/* && tar xzf /backup/palworld-backup-YYYYMMDD-HHMMSS.tar.gz -C /data"

# Start the server again
docker compose up -d
```

### Automate backups with cron

```bash
crontab -e
```

Add this line to back up every day at 3 AM:

```
0 3 * * * docker run --rm -v palworld-saves:/data -v ~/palworld_server:/backup alpine tar czf /backup/palworld-backup-$(date +\%Y\%m\%d-\%H\%M\%S).tar.gz -C /data . >> ~/palworld_server/backup.log 2>&1
```

---

## Shipping the Image to a New Machine

If you want to move to a different host without rebuilding from scratch:

```bash
# On the current host — save the image
docker save palworld-server:local | gzip > palworld-server.tar.gz

# Transfer to the new host
scp palworld-server.tar.gz user@NEW_SERVER_IP:~/palworld_server/

# On the new host — load the image and start
ssh user@NEW_SERVER_IP
cd ~/palworld_server
docker load < palworld-server.tar.gz
docker compose up -d
```

---

## Connecting to the Server

In Palworld, go to **Multiplayer > Join with IP** and enter:

```
YOUR_SERVER_IP:8211
```

To find your server's public IP:

```bash
curl -s ifconfig.me
```

---

## Troubleshooting

**Server not showing up / players can't connect**
- Confirm UDP 8211 is open: `sudo ufw status` or `sudo firewall-cmd --list-ports`
- Check the container is running: `docker compose ps`
- Check for errors: `docker compose logs --tail=50`

**Container keeps restarting**
- Check logs for the crash reason: `docker compose logs --tail=100`
- Ensure the host has enough RAM — Palworld needs at least 8 GB free

**Save data missing after rebuild**
- Saves live in the `palworld-saves` Docker volume, not in the image. As long as you don't run `docker volume rm palworld-saves`, your progress is safe across rebuilds.
