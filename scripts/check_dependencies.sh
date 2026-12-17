#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}==================================================="
echo "Checking System Dependencies"
echo -e "===================================================${NC}\n"

MISSING_DEPS=()
OS_TYPE=$(uname -s)

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to get install instructions
get_install_command() {
    local tool=$1
    case $OS_TYPE in
        Linux)
            if command_exists apt-get; then
                case $tool in
                    aws) echo "curl 'https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip' -o 'awscliv2.zip' && unzip awscliv2.zip && sudo ./aws/install" ;;
                    terraform) echo "wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg && echo 'deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main' | sudo tee /etc/apt/sources.list.d/hashicorp.list && sudo apt update && sudo apt install terraform" ;;
                    jq) echo "sudo apt-get install -y jq" ;;
                    curl) echo "sudo apt-get install -y curl" ;;
                    unzip) echo "sudo apt-get install -y unzip" ;;
                esac
            elif command_exists yum; then
                case $tool in
                    aws) echo "curl 'https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip' -o 'awscliv2.zip' && unzip awscliv2.zip && sudo ./aws/install" ;;
                    terraform) echo "sudo yum install -y yum-utils && sudo yum-config-manager --add-repo https://rpm.releases.hashicorp.com/RHEL/hashicorp.repo && sudo yum -y install terraform" ;;
                    jq) echo "sudo yum install -y jq" ;;
                    curl) echo "sudo yum install -y curl" ;;
                    unzip) echo "sudo yum install -y unzip" ;;
                esac
            fi
            ;;
        Darwin)
            case $tool in
                aws) echo "brew install awscli" ;;
                terraform) echo "brew tap hashicorp/tap && brew install hashicorp/tap/terraform" ;;
                jq) echo "brew install jq" ;;
                curl) echo "brew install curl" ;;
                unzip) echo "brew install unzip" ;;
            esac
            ;;
        *)
            echo "Manual installation required"
            ;;
    esac
}

# Check SSH
echo -n "Checking for SSH client... "
if command_exists ssh; then
    echo -e "${GREEN}✓ Found${NC}"
else
    echo -e "${RED}✗ Not found${NC}"
    MISSING_DEPS+=("ssh")
fi

# Check AWS CLI
echo -n "Checking for AWS CLI... "
if command_exists aws; then
    AWS_VERSION=$(aws --version 2>&1 | cut -d' ' -f1 | cut -d'/' -f2)
    echo -e "${GREEN}✓ Found (v$AWS_VERSION)${NC}"
else
    echo -e "${RED}✗ Not found${NC}"
    MISSING_DEPS+=("aws")
fi

# Check Terraform
echo -n "Checking for Terraform... "
if command_exists terraform; then
    TF_VERSION=$(terraform version | head -n1 | cut -d'v' -f2)
    echo -e "${GREEN}✓ Found (v$TF_VERSION)${NC}"
else
    echo -e "${RED}✗ Not found${NC}"
    MISSING_DEPS+=("terraform")
fi

# Check curl
echo -n "Checking for curl... "
if command_exists curl; then
    echo -e "${GREEN}✓ Found${NC}"
else
    echo -e "${RED}✗ Not found${NC}"
    MISSING_DEPS+=("curl")
fi

# Check jq
echo -n "Checking for jq... "
if command_exists jq; then
    echo -e "${GREEN}✓ Found${NC}"
else
    echo -e "${YELLOW}⚠ Not found (optional but recommended)${NC}"
fi

# Check unzip
echo -n "Checking for unzip... "
if command_exists unzip; then
    echo -e "${GREEN}✓ Found${NC}"
else
    echo -e "${RED}✗ Not found${NC}"
    MISSING_DEPS+=("unzip")
fi

echo ""

# Report missing dependencies
if [ ${#MISSING_DEPS[@]} -eq 0 ]; then
    echo -e "${GREEN}==================================================="
    echo "✓ All required dependencies are installed!"
    echo -e "===================================================${NC}\n"
    exit 0
else
    echo -e "${RED}==================================================="
    echo "Missing Dependencies Detected"
    echo -e "===================================================${NC}\n"
    
    echo -e "${YELLOW}The following tools need to be installed:${NC}"
    for dep in "${MISSING_DEPS[@]}"; do
        echo -e "  • $dep"
    done
    
    echo -e "\n${BLUE}Installation commands for your system ($OS_TYPE):${NC}\n"
    
    for dep in "${MISSING_DEPS[@]}"; do
        install_cmd=$(get_install_command "$dep")
        echo -e "${YELLOW}$dep:${NC}"
        echo -e "  $install_cmd\n"
    done
    
    echo -e "${YELLOW}After installing the missing dependencies, run this script again.${NC}\n"
    exit 1
fi
