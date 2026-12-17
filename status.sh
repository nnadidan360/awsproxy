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
echo "SOCKS5 Proxy Status Check"
echo -e "===================================================${NC}\n"

# Change to terraform directory
cd "$TERRAFORM_DIR" || exit 1

# Check if terraform state exists
if [ ! -f terraform.tfstate ]; then
    echo -e "${RED}✗ No deployment found${NC}"
    echo "Run ./deploy.sh to create the infrastructure"
    exit 1
fi

# Get instance information
echo "Retrieving infrastructure status..."
PROXY_IP=$(terraform output -raw proxy_public_ip 2>/dev/null)
INSTANCE_ID=$(terraform output -raw proxy_instance_id 2>/dev/null)

if [ -z "$INSTANCE_ID" ]; then
    echo -e "${RED}✗ Could not retrieve instance information${NC}"
    exit 1
fi

echo -e "${GREEN}✓ Found deployment${NC}\n"

# Check instance state
echo -e "${BLUE}EC2 Instance Status:${NC}"
INSTANCE_INFO=$(aws ec2 describe-instances --instance-ids "$INSTANCE_ID" --output json 2>/dev/null)

if [ -n "$INSTANCE_INFO" ]; then
    STATE=$(echo "$INSTANCE_INFO" | grep -o '"Name": "running"' | head -1)
    INSTANCE_TYPE=$(echo "$INSTANCE_INFO" | grep -o '"InstanceType": "[^"]*' | cut -d'"' -f4 | head -1)
    LAUNCH_TIME=$(echo "$INSTANCE_INFO" | grep -o '"LaunchTime": "[^"]*' | cut -d'"' -f4 | head -1)
    
    if [ -n "$STATE" ]; then
        echo -e "  Status: ${GREEN}Running ✓${NC}"
    else
        echo -e "  Status: ${RED}Not Running ✗${NC}"
    fi
    
    echo "  Instance ID: $INSTANCE_ID"
    echo "  Instance Type: $INSTANCE_TYPE"
    echo "  Public IP: $PROXY_IP"
    echo "  Launch Time: $LAUNCH_TIME"
else
    echo -e "  ${RED}Could not retrieve instance information${NC}"
fi

echo ""

# Check Dante service status if instance is running
if [ -n "$STATE" ]; then
    echo -e "${BLUE}Dante Service Status:${NC}"
    
    if [ -f "$PRIVATE_KEY" ]; then
        DANTE_STATUS=$(ssh -i "$PRIVATE_KEY" -o StrictHostKeyChecking=no -o ConnectTimeout=5 ubuntu@"$PROXY_IP" "sudo systemctl is-active danted" 2>/dev/null)
        
        if [ "$DANTE_STATUS" = "active" ]; then
            echo -e "  Status: ${GREEN}Active ✓${NC}"
            
            # Get uptime
            UPTIME=$(ssh -i "$PRIVATE_KEY" -o StrictHostKeyChecking=no ubuntu@"$PROXY_IP" "sudo systemctl show danted -p ActiveEnterTimestamp | cut -d'=' -f2" 2>/dev/null)
            echo "  Uptime: Since $UPTIME"
            
            # Get connection count (approximate)
            CONN_COUNT=$(ssh -i "$PRIVATE_KEY" -o StrictHostKeyChecking=no ubuntu@"$PROXY_IP" "sudo ss -tn | grep :1080 | wc -l" 2>/dev/null)
            echo "  Active Connections: $CONN_COUNT"
        else
            echo -e "  Status: ${RED}Inactive ✗${NC}"
        fi
    else
        echo -e "  ${YELLOW}Cannot check - SSH key not found${NC}"
    fi
else
    echo -e "${YELLOW}Instance is not running - cannot check Dante status${NC}"
fi

echo ""

# Check AWS costs (if AWS CLI supports it)
echo -e "${BLUE}Estimated Monthly Cost:${NC}"
echo "  t3.micro: ~\$7-10/month"
echo "  Elastic IP: \$0 (while attached)"
echo "  Data transfer: Variable (based on usage)"

echo ""
echo -e "${BLUE}Management Commands:${NC}"
echo "  View logs:  ./logs.sh"
echo "  Reconnect:  cat connection_info.txt"
echo "  Destroy:    ./destroy.sh"

echo ""

exit 0
