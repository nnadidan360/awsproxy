#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}==================================================="
echo "AWS Credentials Setup & Validation"
echo -e "===================================================${NC}\n"

# Check if AWS CLI is installed
if ! command -v aws &> /dev/null; then
    echo -e "${RED}ERROR: AWS CLI is not installed!${NC}"
    echo "Please install it first by running: ./scripts/check_dependencies.sh"
    exit 1
fi

# Check for existing credentials
HAS_CREDS=false

echo "Checking for existing AWS credentials..."
echo ""

# Check environment variables
if [ -n "$AWS_ACCESS_KEY_ID" ] && [ -n "$AWS_SECRET_ACCESS_KEY" ]; then
    echo -e "${GREEN}✓ Found AWS credentials in environment variables${NC}"
    HAS_CREDS=true
fi

# Check ~/.aws/credentials
if [ -f ~/.aws/credentials ]; then
    if grep -q "aws_access_key_id" ~/.aws/credentials 2>/dev/null; then
        echo -e "${GREEN}✓ Found AWS credentials in ~/.aws/credentials${NC}"
        HAS_CREDS=true
    fi
fi

# Check ~/.aws/config
if [ -f ~/.aws/config ]; then
    echo -e "${GREEN}✓ Found AWS config in ~/.aws/config${NC}"
fi

echo ""

# If no credentials found, prompt for them
if [ "$HAS_CREDS" = false ]; then
    echo -e "${YELLOW}No AWS credentials found. Let's set them up.${NC}\n"
    echo "You have two options:"
    echo "  1. Configure using 'aws configure' (recommended)"
    echo "  2. Use environment variables"
    echo ""
    read -p "Choose option (1 or 2): " option
    
    case $option in
        1)
            echo ""
            echo -e "${BLUE}Running 'aws configure'...${NC}"
            echo "You'll be prompted for:"
            echo "  - AWS Access Key ID"
            echo "  - AWS Secret Access Key"
            echo "  - Default region (use: us-east-1)"
            echo "  - Default output format (use: json)"
            echo ""
            aws configure
            ;;
        2)
            echo ""
            read -p "AWS Access Key ID: " access_key
            read -s -p "AWS Secret Access Key: " secret_key
            echo ""
            read -p "Default Region [us-east-1]: " region
            region=${region:-us-east-1}
            
            export AWS_ACCESS_KEY_ID="$access_key"
            export AWS_SECRET_ACCESS_KEY="$secret_key"
            export AWS_DEFAULT_REGION="$region"
            
            echo ""
            echo -e "${GREEN}✓ Environment variables set${NC}"
            echo -e "${YELLOW}Note: These are temporary. For permanent setup, use option 1.${NC}"
            ;;
        *)
            echo -e "${RED}Invalid option${NC}"
            exit 1
            ;;
    esac
fi

echo ""
echo -e "${BLUE}Validating AWS credentials...${NC}"

# Test credentials
if aws sts get-caller-identity &>/dev/null; then
    echo -e "${GREEN}✓ AWS credentials are valid!${NC}\n"
    
    # Display account information
    ACCOUNT_INFO=$(aws sts get-caller-identity --output json 2>/dev/null)
    
    if [ -n "$ACCOUNT_INFO" ]; then
        ACCOUNT_ID=$(echo "$ACCOUNT_INFO" | grep -o '"Account": "[^"]*' | cut -d'"' -f4)
        USER_ARN=$(echo "$ACCOUNT_INFO" | grep -o '"Arn": "[^"]*' | cut -d'"' -f4)
        USER_ID=$(echo "$ACCOUNT_INFO" | grep -o '"UserId": "[^"]*' | cut -d'"' -f4)
        
        echo -e "${BLUE}AWS Account Information:${NC}"
        echo "  Account ID: $ACCOUNT_ID"
        echo "  User ARN:   $USER_ARN"
        echo "  User ID:    $USER_ID"
    fi
else
    echo -e "${RED}✗ AWS credentials validation failed!${NC}"
    echo ""
    echo "Common issues:"
    echo "  1. Invalid access key or secret key"
    echo "  2. No internet connection"
    echo "  3. AWS service temporary outage"
    echo ""
    echo "Please check your credentials and try again."
    exit 1
fi

echo ""

# Check required permissions
echo -e "${BLUE}Checking IAM permissions...${NC}"

MISSING_PERMS=()

# Check EC2 permissions
if aws ec2 describe-instances --max-results 1 &>/dev/null; then
    echo -e "${GREEN}✓ EC2 permissions OK${NC}"
else
    echo -e "${YELLOW}⚠ EC2 permissions may be limited${NC}"
    MISSING_PERMS+=("EC2")
fi

# Check VPC permissions
if aws ec2 describe-vpcs --max-results 1 &>/dev/null; then
    echo -e "${GREEN}✓ VPC permissions OK${NC}"
else
    echo -e "${YELLOW}⚠ VPC permissions may be limited${NC}"
    MISSING_PERMS+=("VPC")
fi

# Check key pair permissions
if aws ec2 describe-key-pairs &>/dev/null; then
    echo -e "${GREEN}✓ Key Pair permissions OK${NC}"
else
    echo -e "${YELLOW}⚠ Key Pair permissions may be limited${NC}"
    MISSING_PERMS+=("KeyPair")
fi

echo ""

if [ ${#MISSING_PERMS[@]} -gt 0 ]; then
    echo -e "${YELLOW}==================================================="
    echo "Warning: Some permissions may be missing"
    echo -e "===================================================${NC}"
    echo "The following services may require additional IAM permissions:"
    for perm in "${MISSING_PERMS[@]}"; do
        echo "  • $perm"
    done
    echo ""
    echo "Required IAM policies for this project:"
    echo "  • AmazonEC2FullAccess"
    echo "  • AmazonVPCFullAccess"
    echo ""
    echo "You may still proceed, but deployment might fail if permissions are insufficient."
    echo ""
    read -p "Continue anyway? (y/n): " continue_choice
    if [ "$continue_choice" != "y" ]; then
        exit 1
    fi
fi

echo -e "${GREEN}==================================================="
echo "✓ AWS credentials are configured and validated!"
echo -e "===================================================${NC}\n"

exit 0
