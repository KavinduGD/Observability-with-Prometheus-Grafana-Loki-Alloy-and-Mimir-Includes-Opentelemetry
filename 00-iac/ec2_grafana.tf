module "grafana_sg" {
  source = "terraform-aws-modules/security-group/aws"

  name        = "grafana_sg"
  description = "Security group for grafana instance"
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
      from_port   = 3000
      to_port     = 3000
      protocol    = "tcp"
      description = "Custom application access"
      cidr_blocks = "0.0.0.0/0"
    }

  ]
}

module "grafana_instance" {
  source = "terraform-aws-modules/ec2-instance/aws"

  name = "grafana-instance"

  instance_type          = "t3.micro"
  key_name               = var.key_pairs["grafana"].key_pair_name
  ami                    = local.ubuntu_ami_id
  subnet_id              = module.vpc.public_subnets[0]
  vpc_security_group_ids = [module.grafana_sg.security_group_id]
  create_eip             = true

  user_data_base64 = base64encode(<<-EOT
#!/bin/bash

# Grafana Enterprise Installation Script
# Standard paths: /etc/grafana (config), /var/lib/grafana (data)
# Version: 12.2.1

set -e

# Variables
GRAFANA_VERSION="12.2.1"
DOWNLOAD_URL="https://dl.grafana.com/grafana-enterprise/release/$${GRAFANA_VERSION}/grafana-enterprise_$${GRAFANA_VERSION}_18655849634_linux_amd64.deb"
DEB_FILE="grafana-enterprise_$${GRAFANA_VERSION}_18655849634_linux_amd64.deb"
SERVICE="grafana-server"

# Update system
sudo apt update && sudo apt upgrade -y

# Install dependencies
sudo apt-get install -y adduser libfontconfig1 musl

# Download package
wget "$${DOWNLOAD_URL}"

# Install package
sudo dpkg -i "$${DEB_FILE}"

# Reload, enable, and start service
sudo systemctl daemon-reload
sudo systemctl enable "$${SERVICE}"
sudo systemctl start "$${SERVICE}"

echo "Grafana Enterprise installed successfully!"
echo " - Config: /etc/grafana/grafana.ini"
echo " - Data: /var/lib/grafana/"
echo " - Service: systemctl status $${SERVICE}"
echo "Access Grafana UI at http://GrafanaIP:3000 (default admin/admin)"
EOT
  )

  tags = {
    Project_Name  = "Observability_Project"
    Instance_Type = "Grafana"
  }
}