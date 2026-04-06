module "server_sg" {
  source = "terraform-aws-modules/security-group/aws"

  name        = "server_sg"
  description = "Security group for server instance"
  vpc_id      = module.vpc.vpc_id


  ingress_with_cidr_blocks = [
    {
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      description = "SSH access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      description = "Custom application access"
      cidr_blocks = "0.0.0.0/0"
    }
    ,
    # node exporter port
    {
      from_port   = 9100
      to_port     = 9100
      protocol    = "tcp"
      description = "Node Exporter access"
      cidr_blocks = "0.0.0.0/0"
    }


  ]
}

module "server_instance" {
  source = "terraform-aws-modules/ec2-instance/aws"

  name = "server-instance"

  instance_type = "t3.micro"
  key_name      = var.key_pairs["server"].key_pair_name
  ami           = local.ubuntu_ami_id
  #   monitoring    = true
  subnet_id              = module.vpc.public_subnets[0]
  vpc_security_group_ids = [module.server_sg.security_group_id]
  create_eip             = true

  user_data_base64 = base64encode(<<-EOT
#!/bin/bash
#=============================================================
#  Node Setup Script for Monitoring Lecture Environment
#-------------------------------------------------------------
#  This script installs and configures:
#   1. Basic System Setup
#   2. Node Exporter (for Prometheus)
#   3. nginx Web Server (for testing and demonstration)

#  Version: 2.0
#  Tested on: Ubuntu 22.04 LTS
#=============================================================

set -e  # Exit immediately if a command fails

#-------------------------------------------------------------
# 1. Basic System Setup
#-------------------------------------------------------------
echo "===== [1/6] Setting up basic system configuration ====="
echo "Setting hostname to web01..."
echo "web01" > /etc/hostname
hostname web01

echo "Updating and upgrading system packages..."
apt update -y && apt upgrade -y

echo "Installing essential utilities (zip)..."
apt install -y zip unzip 

#-------------------------------------------------------------
# 2. Install and Configure Node Exporter
#-------------------------------------------------------------
echo "===== [2/6] Installing Prometheus Node Exporter ====="

mkdir -p /tmp/exporter
cd /tmp/exporter

NODE_VERSION="1.10.2"
echo "Downloading Node Exporter v$${NODE_VERSION}..."
wget -q https://github.com/prometheus/node_exporter/releases/download/v$${NODE_VERSION}/node_exporter-$${NODE_VERSION}.linux-amd64.tar.gz

echo "Extracting Node Exporter..."
tar xzf node_exporter-$${NODE_VERSION}.linux-amd64.tar.gz

echo "Moving binary to /var/lib/node..."
mkdir -p /var/lib/node
mv node_exporter-$${NODE_VERSION}.linux-amd64/node_exporter /var/lib/node/

echo "Creating prometheus system user..."
groupadd --system prometheus || true
useradd -s /sbin/nologin --system -g prometheus prometheus || true

chown -R prometheus:prometheus /var/lib/node/
chmod -R 775 /var/lib/node

echo "Creating Node Exporter systemd service..."
cat <<EOF > /etc/systemd/system/node.service
[Unit]
Description=Prometheus Node Exporter
Documentation=https://prometheus.io/docs/introduction/overview/
Wants=network-online.target
After=network-online.target

[Service]
Type=simple
User=prometheus
Group=prometheus
ExecReload=/bin/kill -HUP \$MAINPID
ExecStart=/var/lib/node/node_exporter
SyslogIdentifier=prometheus_node_exporter
Restart=always

[Install]
WantedBy=multi-user.target
EOF

echo "Enabling and starting Node Exporter..."
systemctl daemon-reload
systemctl enable --now node
systemctl status node --no-pager

echo "✅ Node Exporter setup completed."

#-------------------------------------------------------------
# 3. Install and Configure nginx Web Server
#-------------------------------------------------------------
echo "===== [3/6] Installing nginx Web Server ====="
apt install -y nginx
systemctl enable --now nginx
echo "✅ nginx setup completed."

#-------------------------------------------------------------
# 4. Final Summary
#-------------------------------------------------------------
echo "============================================================="
echo "🎉  Setup completed successfully!"
echo "-------------------------------------------------------------"
echo " Node Exporter  : Running on port 9100"
echo " nginx Web Server: Running on port 80"
echo " SSH Access     : Available on port 22"

EOT
  )

  tags = {
    Project_Name  = "Observability_Project"
    Instance_Type = "Server"
  }
}