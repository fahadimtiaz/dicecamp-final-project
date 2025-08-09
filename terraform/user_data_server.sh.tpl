#!/bin/bash
set -xe

# install dnf tools, docker, docker-compose
dnf update -y
dnf install -y docker
systemctl enable --now docker
usermod -aG docker ec2-user

curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose

# create docker-compose file that pulls server image
cat > /home/ec2-user/docker-compose-server.yml <<EOF
version: "3.8"
services:
  server:
    image: ${dockerhub_user}/${replace(server_image,"${dockerhub_user}/","")}
    ports:
      - "8080:8080"
    restart: unless-stopped
EOF

cd /home/ec2-user
/usr/local/bin/docker-compose -f docker-compose-server.yml pull || true
/usr/local/bin/docker-compose -f docker-compose-server.yml up -d
chown -R ec2-user:ec2-user /home/ec2-user
