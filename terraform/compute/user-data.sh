#!/bin/bash

export HOME=/root
# Wait for volume to be available
sleep 10

# Find EBS device (common mapping)
DEVICE="/dev/nvme1n1"

# Wait for volume to be available
sleep 10

# Find EBS device (common mapping)
DEVICE="/dev/nvme1n1"

# Format volume (only first time)
mkfs -t ext4 $DEVICE

# Create mount point
mkdir -p /models

# Mount volume
mount $DEVICE /models

#Change owner to ec2-user
chown -R ec2-user:ec2-user /models

# Persist mount
echo "$DEVICE /models ext4 defaults,nofail 0 2" >> /etc/fstab

# Set Ollama model path
export OLLAMA_MODELS=/models

echo "===== Updating system ====="
yum update -y

echo "===== Installing dependencies ====="
yum install -y curl

echo "===== Installing Ollama ====="
curl -fsSL https://ollama.com/install.sh | sh

echo "===== Creating Ollama systemd service ====="
cat <<EOF > /etc/systemd/system/ollama.service
[Unit]
Description=Ollama Service
After=network.target

[Service]
User=ec2-user
Environment="OLLAMA_MODELS=/models"
Environment="HOME=/home/ec2-user"
ExecStart=/usr/local/bin/ollama serve
Restart=always
Environment="OLLAMA_HOST=0.0.0.0"

[Install]
WantedBy=multi-user.target
EOF

echo "===== Starting Ollama service ====="
systemctl daemon-reexec
systemctl daemon-reload
systemctl enable ollama
systemctl start ollama

echo "===== Waiting for Ollama to be ready ====="
sleep 15

# Retry logic (important)
for i in {1..5}; do
  if curl -s http://localhost:11434 > /dev/null; then
    echo "Ollama is up"
    break
  fi
  echo "Waiting for Ollama..."
  sleep 10
done



echo "===== Pulling Llama3 model ====="
OLLAMA_MODELS=/models ollama pull llama3:8b-instruct-q4_K_M

echo "===== Pulling embedding model ====="
OLLAMA_MODELS=/models ollama pull nomic-embed-text

echo "===== Setup Complete ====="