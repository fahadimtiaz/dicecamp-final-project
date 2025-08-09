#!/bin/bash
set -xe

dnf update -y
dnf install -y docker
systemctl enable --now docker
usermod -aG docker ec2-user

curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose

# create prometheus directory and config
mkdir -p /home/ec2-user/prometheus-data
cat > /home/ec2-user/prometheus-data/prometheus.yml <<EOF
global:
  scrape_interval: 5s

scrape_configs:
  - job_name: "client"
    static_configs:
      - targets: ["client:3000"]

  - job_name: "server"
    static_configs:
      - targets: ["${server_private}:8080"]
EOF

# create docker-compose for client, prometheus, grafana
cat > /home/ec2-user/docker-compose-client.yml <<'EOF'
version: "3.8"
services:
  client:
    image: ${dockerhub_user}/${replace(client_image,"${dockerhub_user}/","")}
    environment:
      - SERVER_URL=http://${server_private}:8080/file
    ports:
      - "3000:3000"
    restart: unless-stopped

  prometheus:
    image: prom/prometheus:latest
    volumes:
      - ./prometheus-data:/etc/prometheus
    ports:
      - "9090:9090"
    restart: unless-stopped

  grafana:
    image: grafana/grafana:latest
    ports:
      - "3001:3000"
    restart: unless-stopped
EOF

cd /home/ec2-user
/usr/local/bin/docker-compose -f docker-compose-client.yml pull || true
/usr/local/bin/docker-compose -f docker-compose-client.yml up -d
chown -R ec2-user:ec2-user /home/ec2-user
