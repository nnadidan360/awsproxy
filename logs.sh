#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TERRAFORM_DIR="$SCRIPT_DIR/terraform"
OUTPUT_DIR="$SCRIPT_DIR/output"
PRIVATE_KEY="$OUTPUT_DIR/socks-proxy-key.pem"

echo -e "${BLUE}==================================================="
echo "SOCKS5 Proxy Logs"
echo -e "===================================================${NC}\n"

# Change to terraform directory
cd "$TERRAFORM_DIR" || exit 1

# Check if terraform state exists
if [ ! -f terraform.tfstate ]; then
    echo -e "${RED}✗ No deployment found${NC}"
    exit 1
fi

# Get instance information
PROXY_IP=$(terraform output -raw proxy_public_ip 2>/dev/null)

if [ -z "$PROXY_IP" ]; then
    echo -e "${RED}✗ Could not retrieve proxy IP${NC}"
    exit 1
fi

if [ ! -f "$PRIVATE_KEY" ]; then
    echo -e "${RED}✗ SSH key not found${NC}"
    exit 1
fi

# Display menu
echo "Select log to view:"
echo "  1. Dante installation log"
echo "  2. Dante service logs (last 50 lines)"
echo "  3. Dante service logs (follow/live)"
echo "  4. System logs"
echo "  5. All logs"
echo ""
read -p "Choice (1-5): " choice

echo ""

case $choice in
    1)
        echo -e "${BLUE}Dante Installation Log:${NC}\n"
        ssh -i "$PRIVATE_KEY" -o StrictHostKeyChecking=no ubuntu@"$PROXY_IP" "sudo cat /var/log/dante-install.log"
        ;;
    2)
        echo -e "${BLUE}Dante Service Logs (last 50 lines):${NC}\n"
        ssh -i "$PRIVATE_KEY" -o StrictHostKeyChecking=no ubuntu@"$PROXY_IP" "sudo journalctl -u danted -n 50 --no-pager"
        ;;
    3)
        echo -e "${BLUE}Dante Service Logs (live - press Ctrl+C to exit):${NC}\n"
        ssh -i "$PRIVATE_KEY" -o StrictHostKeyChecking=no ubuntu@"$PROXY_IP" "sudo journalctl -u danted -f"
        ;;
    4)
        echo -e "${BLUE}System Logs (last 50 lines):${NC}\n"
        ssh -i "$PRIVATE_KEY" -o StrictHostKeyChecking=no ubuntu@"$PROXY_IP" "sudo journalctl -n 50 --no-pager"
        ;;
    5)
        echo -e "${BLUE}Installation Log:${NC}\n"
        ssh -i "$PRIVATE_KEY" -o StrictHostKeyChecking=no ubuntu@"$PROXY_IP" "sudo cat /var/log/dante-install.log"
        echo -e "\n${BLUE}Service Logs:${NC}\n"
        ssh -i "$PRIVATE_KEY" -o StrictHostKeyChecking=no ubuntu@"$PROXY_IP" "sudo journalctl -u danted -n 50 --no-pager"
        ;;
    *)
        echo -e "${RED}Invalid choice${NC}"
        exit 1
        ;;
esac

echo ""

exit 0
