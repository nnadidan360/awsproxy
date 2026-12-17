#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
OUTPUT_DIR="$PROJECT_DIR/output"
KEY_NAME="socks-proxy-key"
PRIVATE_KEY="$OUTPUT_DIR/$KEY_NAME.pem"
PUBLIC_KEY="$OUTPUT_DIR/$KEY_NAME.pub"

echo -e "${BLUE}==================================================="
echo "SSH Key Generation for EC2 Access"
echo -e "===================================================${NC}\n"

# Create output directory
mkdir -p "$OUTPUT_DIR"

# Check if key already exists
if [ -f "$PRIVATE_KEY" ]; then
    echo -e "${YELLOW}SSH key already exists at: $PRIVATE_KEY${NC}"
    read -p "Do you want to overwrite it? (y/n): " overwrite
    
    if [ "$overwrite" != "y" ]; then
        echo -e "${GREEN}Using existing SSH key${NC}\n"
        
        # Ensure correct permissions
        chmod 400 "$PRIVATE_KEY"
        
        # Display public key
        if [ -f "$PUBLIC_KEY" ]; then
            echo -e "${BLUE}Public key content:${NC}"
            cat "$PUBLIC_KEY"
            echo ""
        fi
        
        exit 0
    fi
    
    echo "Removing old key..."
    rm -f "$PRIVATE_KEY" "$PUBLIC_KEY"
fi

echo "Generating new SSH key pair..."
echo ""

# Generate SSH key pair
# Try ED25519 first (more secure and faster), fall back to RSA if not supported
if ssh-keygen -t ed25519 -f "$PRIVATE_KEY" -N "" -C "socks-proxy-ec2-key" &>/dev/null; then
    echo -e "${GREEN}✓ Generated ED25519 key pair${NC}"
elif ssh-keygen -t rsa -b 4096 -f "$PRIVATE_KEY" -N "" -C "socks-proxy-ec2-key" &>/dev/null; then
    echo -e "${GREEN}✓ Generated RSA-4096 key pair${NC}"
else
    echo -e "${RED}✗ Failed to generate SSH key${NC}"
    exit 1
fi

# Set correct permissions
chmod 400 "$PRIVATE_KEY"
chmod 644 "$PUBLIC_KEY"

echo -e "${GREEN}✓ Set correct permissions (400 for private key)${NC}"
echo ""

echo -e "${BLUE}==================================================="
echo "SSH Key Generated Successfully!"
echo -e "===================================================${NC}"
echo "Private key: $PRIVATE_KEY"
echo "Public key:  $PUBLIC_KEY"
echo ""
echo -e "${YELLOW}IMPORTANT: Keep your private key secure!${NC}"
echo "The private key will be used to access your EC2 instance."
echo ""
echo -e "${BLUE}Public key content:${NC}"
cat "$PUBLIC_KEY"
echo ""

exit 0
