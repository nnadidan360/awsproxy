#!/bin/bash

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m' # No Color

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TERRAFORM_DIR="$SCRIPT_DIR/terraform"
SCRIPTS_DIR="$SCRIPT_DIR/scripts"
OUTPUT_DIR="$SCRIPT_DIR/output"

echo -e "${CYAN}${BOLD}"
echo "╔═════════════════════════════════════════════════════╗"
echo "║                                                     ║"
echo "║     AWS SOCKS5 Proxy Automated Deployment          ║"
echo "║                                                     ║"
echo "╚═════════════════════════════════════════════════════╝"
echo -e "${NC}\n"

# Step 1: Check dependencies
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}Step 1: Checking Dependencies${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

bash "$SCRIPTS_DIR/check_dependencies.sh"
if [ $? -ne 0 ]; then
    echo -e "\n${RED}Dependency check failed. Please install missing dependencies.${NC}"
    exit 1
fi

# Step 2: Setup AWS credentials
echo -e "\n${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}Step 2: AWS Credentials Setup${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

bash "$SCRIPTS_DIR/setup_aws_credentials.sh"
if [ $? -ne 0 ]; then
    echo -e "\n${RED}AWS credentials setup failed.${NC}"
    exit 1
fi

# Step 3: Generate SSH key
echo -e "\n${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}Step 3: SSH Key Generation${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

bash "$SCRIPTS_DIR/generate_ssh_key.sh"
if [ $? -ne 0 ]; then
    echo -e "\n${RED}SSH key generation failed.${NC}"
    exit 1
fi

# Step 4: Select AWS Region
echo -e "\n${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}Step 4: Select AWS Region${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

echo "Select the AWS region for your SOCKS5 proxy deployment:"
echo ""
echo "  1. ${GREEN}us-east-1${NC} - N. Virginia (Covers NYC, Buffalo, Georgia/Atlanta)"
echo "  2. ${GREEN}us-west-1${NC} - N. California (Covers Bay Area, Leandro, San Francisco)"
echo "  3. ${GREEN}us-west-2${NC} - Oregon (Alternative West Coast)"
echo ""
read -p "Enter your choice (1-3) [1]: " region_choice
region_choice=${region_choice:-1}

case $region_choice in
    1)
        AWS_REGION="us-east-1"
        REGION_NAME="N. Virginia (East Coast)"
        ;;
    2)
        AWS_REGION="us-west-1"
        REGION_NAME="N. California (West Coast)"
        ;;
    3)
        AWS_REGION="us-west-2"
        REGION_NAME="Oregon (West Coast)"
        ;;
    *)
        echo -e "${RED}Invalid choice. Defaulting to us-east-1${NC}"
        AWS_REGION="us-east-1"
        REGION_NAME="N. Virginia (East Coast)"
        ;;
esac

echo ""
echo -e "${GREEN}✓ Selected region: $AWS_REGION ($REGION_NAME)${NC}"
echo ""

# Step 5: Configure SOCKS credentials
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}Step 5: SOCKS5 Proxy Credentials${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

# Check if credentials are in environment
if [ -n "$SOCKS_USERNAME" ] && [ -n "$SOCKS_PASSWORD" ]; then
    echo -e "${GREEN}✓ Using SOCKS credentials from environment variables${NC}"
else
    # Check if .env file exists
    if [ -f "$SCRIPT_DIR/.env" ]; then
        echo "Found .env file, loading credentials..."
        source "$SCRIPT_DIR/.env"
    fi
    
    # Still no credentials? Prompt user
    if [ -z "$SOCKS_USERNAME" ] || [ -z "$SOCKS_PASSWORD" ]; then
        echo "Please provide SOCKS5 proxy credentials:"
        read -p "Username [proxyuser]: " SOCKS_USERNAME
        SOCKS_USERNAME=${SOCKS_USERNAME:-proxyuser}
        
        read -s -p "Password: " SOCKS_PASSWORD
        echo ""
        
        if [ -z "$SOCKS_PASSWORD" ]; then
            echo -e "${RED}Password cannot be empty${NC}"
            exit 1
        fi
        
        # Ask if user wants to save credentials
        read -p "Save credentials to .env file? (y/n): " save_creds
        if [ "$save_creds" = "y" ]; then
            cat > "$SCRIPT_DIR/.env" << EOF
# SOCKS5 Proxy Credentials
SOCKS_USERNAME=$SOCKS_USERNAME
SOCKS_PASSWORD=$SOCKS_PASSWORD
EOF
            chmod 600 "$SCRIPT_DIR/.env"
            echo -e "${GREEN}✓ Credentials saved to .env${NC}"
        fi
    fi
fi

echo ""
echo "SOCKS Username: $SOCKS_USERNAME"
echo "SOCKS Password: $(echo $SOCKS_PASSWORD | sed 's/./*/g')"
echo ""

# Step 6: Create terraform.tfvars
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}Step 6: Generating Terraform Configuration${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

# Read SSH public key
SSH_PUBLIC_KEY=$(cat "$OUTPUT_DIR/socks-proxy-key.pub")

# Get current public IP for SSH restriction (optional)
echo "Detecting your public IP address..."
MY_IP=$(curl -s https://ipinfo.io/ip 2>/dev/null || echo "0.0.0.0")
if [ "$MY_IP" != "0.0.0.0" ]; then
    echo -e "${GREEN}✓ Detected IP: $MY_IP${NC}"
    read -p "Restrict SSH access to your IP only? (y/n) [recommended]: " restrict_ssh
    if [ "$restrict_ssh" = "y" ]; then
        ALLOWED_SSH_CIDR="$MY_IP/32"
    else
        ALLOWED_SSH_CIDR="0.0.0.0/0"
    fi
else
    echo -e "${YELLOW}⚠ Could not detect public IP, allowing SSH from anywhere${NC}"
    ALLOWED_SSH_CIDR="0.0.0.0/0"
fi

# Create terraform.tfvars
cat > "$TERRAFORM_DIR/terraform.tfvars" << EOF
# AWS Configuration
aws_region = "$AWS_REGION"

# Project Configuration
project_name = "socks-proxy"

# Network Configuration
vpc_cidr           = "10.0.0.0/16"
public_subnet_cidr = "10.0.1.0/24"

# Instance Configuration
instance_type = "t3.micro"

# SSH Configuration
ssh_public_key   = "$SSH_PUBLIC_KEY"
allowed_ssh_cidr = "$ALLOWED_SSH_CIDR"

# SOCKS5 Configuration
socks_username     = "$SOCKS_USERNAME"
socks_password     = "$SOCKS_PASSWORD"
socks_port         = 1080
allowed_socks_cidr = "0.0.0.0/0"
EOF

echo -e "${GREEN}✓ Created terraform.tfvars${NC}\n"

# Step 7: Initialize Terraform
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}Step 7: Initializing Terraform${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

cd "$TERRAFORM_DIR"
terraform init

echo -e "\n${GREEN}✓ Terraform initialized${NC}\n"

# Step 8: Plan deployment
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}Step 8: Planning Deployment${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

terraform plan -out=tfplan

echo ""
read -p "Do you want to proceed with deployment? (yes/no): " proceed

if [ "$proceed" != "yes" ]; then
    echo -e "${YELLOW}Deployment cancelled${NC}"
    exit 0
fi

# Step 9: Apply Terraform
echo -e "\n${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}Step 9: Deploying Infrastructure${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

terraform apply tfplan

echo -e "\n${GREEN}✓ Infrastructure deployed!${NC}\n"

# Step 10: Wait for instance and test
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}Step 10: Waiting for Instance & Testing Connection${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

echo "Waiting 30 seconds for instance to fully initialize..."
sleep 30

bash "$SCRIPTS_DIR/test_connection.sh"

# Step 11: Display connection information
echo -e "\n${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}Step 11: Connection Information${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

PROXY_IP=$(terraform output -raw proxy_public_ip)
PROXY_URL="socks5://$SOCKS_USERNAME:$SOCKS_PASSWORD@$PROXY_IP:1080"

# Save connection info
cat > "$SCRIPT_DIR/connection_info.txt" << EOF
╔═════════════════════════════════════════════════════╗
║     SOCKS5 Proxy Connection Information             ║
╚═════════════════════════════════════════════════════╝

Deployment Region:
  AWS Region: $AWS_REGION
  Location: $REGION_NAME

Proxy Details:
  Host: $PROXY_IP
  Port: 1080
  Protocol: SOCKS5
  Username: $SOCKS_USERNAME
  Password: $SOCKS_PASSWORD

Proxy URL:
  $PROXY_URL

SSH Access:
  ssh -i output/socks-proxy-key.pem ubuntu@$PROXY_IP

Test Command:
  curl -x $PROXY_URL https://ipinfo.io

Browser Configuration:
  1. Open browser proxy settings
  2. Select "Manual proxy configuration"
  3. SOCKS Host: $PROXY_IP
  4. Port: 1080
  5. SOCKS v5: Yes
  6. Enable "Proxy DNS when using SOCKS v5"

Management Commands:
  Check status:  ./status.sh
  View logs:     ./logs.sh
  Destroy:       ./destroy.sh

Generated: $(date)
EOF

echo -e "${GREEN}${BOLD}"
cat "$SCRIPT_DIR/connection_info.txt"
echo -e "${NC}"

echo -e "${CYAN}${BOLD}╔═════════════════════════════════════════════════════╗"
echo "║                                                     ║"
echo "║     ✓ Deployment Complete!                         ║"
echo "║                                                     ║"
echo "╚═════════════════════════════════════════════════════╝"
echo -e "${NC}\n"

echo -e "${GREEN}Connection information saved to: connection_info.txt${NC}\n"

exit 0
