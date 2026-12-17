#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
TERRAFORM_DIR="$PROJECT_DIR/terraform"
OUTPUT_DIR="$PROJECT_DIR/output"
PRIVATE_KEY="$OUTPUT_DIR/socks-proxy-key.pem"

echo -e "${BLUE}==================================================="
echo "Testing SOCKS5 Proxy Connection"
echo -e "===================================================${NC}\n"

# Change to terraform directory
cd "$TERRAFORM_DIR" || exit 1

# Check if terraform state exists
if [ ! -f terraform.tfstate ]; then
    echo -e "${RED}✗ No Terraform state found${NC}"
    echo "Please run ./deploy.sh first"
    exit 1
fi

# Get outputs from Terraform
echo "Getting connection information from Terraform..."
PROXY_IP=$(terraform output -raw proxy_public_ip 2>/dev/null)
INSTANCE_ID=$(terraform output -raw proxy_instance_id 2>/dev/null)
SOCKS_PORT=$(terraform output -json socks_proxy_config 2>/dev/null | grep -o '"port":[0-9]*' | cut -d':' -f2)

if [ -z "$PROXY_IP" ]; then
    echo -e "${RED}✗ Could not get proxy IP from Terraform${NC}"
    exit 1
fi

echo -e "${GREEN}✓ Proxy IP: $PROXY_IP${NC}"
echo ""

# Test 1: Check if instance is running
echo -e "${BLUE}[Test 1/5] Checking EC2 instance status...${NC}"
INSTANCE_STATE=$(aws ec2 describe-instances --instance-ids "$INSTANCE_ID" --query 'Reservations[0].Instances[0].State.Name' --output text 2>/dev/null)

if [ "$INSTANCE_STATE" = "running" ]; then
    echo -e "${GREEN}✓ Instance is running${NC}\n"
else
    echo -e "${RED}✗ Instance is not running (state: $INSTANCE_STATE)${NC}\n"
    exit 1
fi

# Test 2: Wait for SSH to be available
echo -e "${BLUE}[Test 2/5] Testing SSH connectivity...${NC}"
MAX_RETRIES=30
RETRY_COUNT=0

while [ $RETRY_COUNT -lt $MAX_RETRIES ]; do
    if ssh -i "$PRIVATE_KEY" -o StrictHostKeyChecking=no -o ConnectTimeout=5 ubuntu@"$PROXY_IP" "echo 'SSH connection successful'" &>/dev/null; then
        echo -e "${GREEN}✓ SSH connection successful${NC}\n"
        break
    else
        RETRY_COUNT=$((RETRY_COUNT + 1))
        if [ $RETRY_COUNT -eq $MAX_RETRIES ]; then
            echo -e "${RED}✗ SSH connection failed after $MAX_RETRIES attempts${NC}"
            echo "This might be due to:"
            echo "  - Instance still initializing"
            echo "  - Security group blocking your IP"
            echo "  - Network connectivity issues"
            exit 1
        fi
        echo -n "."
        sleep 2
    fi
done

# Test 3: Check Dante service status
echo -e "${BLUE}[Test 3/5] Checking Dante service status...${NC}"
DANTE_STATUS=$(ssh -i "$PRIVATE_KEY" -o StrictHostKeyChecking=no ubuntu@"$PROXY_IP" "sudo systemctl is-active danted" 2>/dev/null)

if [ "$DANTE_STATUS" = "active" ]; then
    echo -e "${GREEN}✓ Dante service is running${NC}\n"
else
    echo -e "${RED}✗ Dante service is not running${NC}"
    echo "Checking logs..."
    ssh -i "$PRIVATE_KEY" -o StrictHostKeyChecking=no ubuntu@"$PROXY_IP" "sudo journalctl -u danted -n 20 --no-pager"
    exit 1
fi

# Test 4: Test SOCKS5 proxy without authentication (should fail)
echo -e "${BLUE}[Test 4/5] Testing authentication requirement...${NC}"
if curl -x socks5://"$PROXY_IP":"$SOCKS_PORT" --connect-timeout 5 -s https://ipinfo.io &>/dev/null; then
    echo -e "${YELLOW}⚠ Warning: Proxy accessible without authentication${NC}\n"
else
    echo -e "${GREEN}✓ Authentication is required (as expected)${NC}\n"
fi

# Test 5: Test SOCKS5 proxy with authentication
echo -e "${BLUE}[Test 5/5] Testing proxy with authentication...${NC}"

# Read credentials from terraform.tfvars
if [ -f "$TERRAFORM_DIR/terraform.tfvars" ]; then
    SOCKS_USERNAME=$(grep '^socks_username' "$TERRAFORM_DIR/terraform.tfvars" | cut -d'"' -f2)
    SOCKS_PASSWORD=$(grep '^socks_password' "$TERRAFORM_DIR/terraform.tfvars" | cut -d'"' -f2)
    
    if [ -n "$SOCKS_USERNAME" ] && [ -n "$SOCKS_PASSWORD" ]; then
        PROXY_RESPONSE=$(curl -x socks5://"$SOCKS_USERNAME":"$SOCKS_PASSWORD"@"$PROXY_IP":"$SOCKS_PORT" -s --connect-timeout 10 https://ipinfo.io 2>&1)
        
        if echo "$PROXY_RESPONSE" | grep -q "ip"; then
            echo -e "${GREEN}✓ Proxy is working with authentication!${NC}\n"
            echo -e "${BLUE}Response from ipinfo.io:${NC}"
            echo "$PROXY_RESPONSE"
            echo ""
        else
            echo -e "${RED}✗ Proxy connection failed${NC}"
            echo "Response: $PROXY_RESPONSE"
            exit 1
        fi
    else
        echo -e "${YELLOW}⚠ Could not read credentials from terraform.tfvars${NC}"
        echo "Skipping authenticated proxy test"
    fi
else
    echo -e "${YELLOW}⚠ terraform.tfvars not found${NC}"
    echo "Skipping authenticated proxy test"
fi

echo -e "${GREEN}==================================================="
echo "✓ All tests passed! Your SOCKS5 proxy is working!"
echo -e "===================================================${NC}\n"

exit 0
