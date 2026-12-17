#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
NC='\033[0m' # No Color

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TERRAFORM_DIR="$SCRIPT_DIR/terraform"

echo -e "${RED}${BOLD}==================================================="
echo "SOCKS5 Proxy Infrastructure Destruction"
echo -e "===================================================${NC}\n"

# Change to terraform directory
cd "$TERRAFORM_DIR" || exit 1

# Check if terraform state exists
if [ ! -f terraform.tfstate ]; then
    echo -e "${YELLOW}No deployment found - nothing to destroy${NC}"
    exit 0
fi

# Show what will be destroyed
echo -e "${YELLOW}The following resources will be DESTROYED:${NC}\n"
terraform show -no-color | grep "resource\|id" | head -20

echo ""
echo -e "${RED}${BOLD}⚠️  WARNING: This action cannot be undone! ⚠️${NC}"
echo ""
echo "This will permanently delete:"
echo "  • EC2 instance and all data on it"
echo "  • Elastic IP address"
echo "  • VPC and all networking components"
echo "  • Security groups"
echo "  • SSH key pair in AWS"
echo ""
echo -e "${YELLOW}Your local files (SSH keys, configs) will be preserved.${NC}"
echo ""

read -p "Type 'yes' to confirm destruction: " confirm

if [ "$confirm" != "yes" ]; then
    echo -e "\n${GREEN}Destruction cancelled${NC}"
    exit 0
fi

echo ""
echo -e "${BLUE}Destroying infrastructure...${NC}\n"

terraform destroy -auto-approve

if [ $? -eq 0 ]; then
    echo ""
    echo -e "${GREEN}==================================================="
    echo "✓ Infrastructure successfully destroyed"
    echo -e "===================================================${NC}\n"
    
    echo "Local files preserved:"
    echo "  • SSH keys in output/"
    echo "  • Terraform configurations"
    echo "  • Connection info"
    echo ""
    echo "To completely remove everything, run:"
    echo "  rm -rf output/ terraform.tfstate* terraform/.terraform* connection_info.txt .env"
    echo ""
else
    echo ""
    echo -e "${RED}==================================================="
    echo "✗ Destruction failed"
    echo -e "===================================================${NC}\n"
    echo "Some resources may still exist. Check AWS console or run:"
    echo "  terraform show"
    exit 1
fi

exit 0
