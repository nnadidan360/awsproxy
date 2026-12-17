# AWS SOCKS5 Proxy with Dante - Automated Deployment

Fully automated deployment of a personal SOCKS5 proxy server on AWS EC2 using Dante SOCKS server on Ubuntu 22.04 LTS.

## 🚀 Quick Start

```bash
./deploy.sh
```

That's it! The script will:
- Check and install dependencies
- Configure AWS credentials
- Generate SSH keys
- Deploy infrastructure on AWS
- Install and configure Dante SOCKS server
- Test the connection
- Display connection information

## 📋 Prerequisites

- **AWS Account** with programmatic access
- **Linux/macOS** or Windows WSL
- **Internet connection**

All other dependencies (AWS CLI, Terraform, etc.) will be checked and you'll be guided through installation if needed.

## 🌍 Supported Regions

The deployment supports multiple AWS regions. During deployment, you'll be prompted to select:

1. **us-east-1** (N. Virginia) - **East Coast**
   - Covers: New York City, Buffalo, Georgia, Atlanta
   - Latency: Lowest for East Coast US
   
2. **us-west-1** (N. California) - **West Coast**  
   - Covers: Bay Area, San Francisco, Leandro, San Jose
   - Latency: Lowest for California/West Coast
   
3. **us-west-2** (Oregon) - **Alternative West Coast**
   - Covers: Pacific Northwest
   - Latency: Good for West Coast US

The deployment script will interactively prompt you to choose your preferred region.

📖 **For detailed region information, see [REGIONS.md](REGIONS.md)**

## 🏗️ What Gets Deployed

The deployment creates the following AWS resources in your selected region (us-east-1, us-west-1, or us-west-2):

- **VPC** (10.0.0.0/16) - Isolated network
- **Public Subnet** (10.0.1.0/24) - For proxy instance
- **Internet Gateway** - For internet access
- **Route Table** - For routing traffic
- **Security Groups**:
  - SSH access (port 22)
  - SOCKS5 access (port 1080)
- **EC2 Instance** (t3.micro, Ubuntu 22.04 LTS)
- **Elastic IP** - Static public IP address
- **SSH Key Pair** - For secure access
- **Dante SOCKS Server** - Configured with username/password auth

## 📖 Detailed Setup Instructions

### Step 1: Clone or Download This Repository

```bash
cd /home/nnadidan360/personal/aws
```

### Step 2: Run the Deployment Script

```bash
./deploy.sh
```

The script will guide you through:

1. **Dependency Check**: Verifies AWS CLI, Terraform, etc. are installed
2. **AWS Credentials**: Sets up and validates your AWS access
3. **SSH Keys**: Generates a secure key pair for EC2 access
4. **SOCKS Credentials**: Prompts for proxy username/password
5. **Infrastructure Planning**: Shows what will be created
6. **Deployment**: Creates all AWS resources
7. **Testing**: Validates the proxy is working
8. **Connection Info**: Displays how to use your proxy

### Step 3: Configure Your Applications

After deployment, you'll receive connection information like:

```
Host: 1.2.3.4
Port: 1080
Protocol: SOCKS5
Username: proxyuser
Password: your-password
```

## 🔧 Configuration Options

### Environment Variables

Create a `.env` file (copied from `.env.example`):

```bash
cp .env.example .env
```

Edit `.env` to customize:

```bash
# SOCKS5 credentials
SOCKS_USERNAME=proxyuser
SOCKS_PASSWORD=your_secure_password

# AWS region (optional)
AWS_DEFAULT_REGION=us-east-1

# Instance type (optional)
INSTANCE_TYPE=t3.micro
```

### Terraform Variables

Advanced users can directly edit `terraform/terraform.tfvars` for more control:

```hcl
# Network configuration
vpc_cidr           = "10.0.0.0/16"
public_subnet_cidr = "10.0.1.0/24"

# Instance configuration
instance_type = "t3.micro"  # or t3.small, t3.medium, etc.

# Security configuration
allowed_ssh_cidr   = "YOUR_IP/32"      # Restrict SSH to your IP
allowed_socks_cidr = "YOUR_IP/32"      # Restrict proxy to your IP

# SOCKS configuration
socks_port = 1080  # Default SOCKS5 port
```

## 🌐 Client Configuration

### Firefox

1. Open Settings → Network Settings
2. Select "Manual proxy configuration"
3. SOCKS Host: `YOUR_PROXY_IP`
4. Port: `1080`
5. Select "SOCKS v5"
6. Enable "Proxy DNS when using SOCKS v5"

### Chrome/Chromium

Launch with proxy:

```bash
google-chrome --proxy-server="socks5://YOUR_PROXY_IP:1080"
```

### macOS System-Wide

```bash
networksetup -setsocksfirewallproxy Wi-Fi YOUR_PROXY_IP 1080
```

### Linux System-Wide

Add to `~/.bashrc` or `~/.zshrc`:

```bash
export ALL_PROXY=socks5://username:password@YOUR_PROXY_IP:1080
```

### curl Command Line

```bash
curl -x socks5://username:password@YOUR_PROXY_IP:1080 https://ipinfo.io
```

## 🛠️ Management Commands

### Check Status

```bash
./status.sh
```

Shows:
- EC2 instance state
- Dante service status
- Active connections
- Uptime information

### View Logs

```bash
./logs.sh
```

Options:
1. Installation logs
2. Service logs (last 50 lines)
3. Live logs (follow mode)
4. System logs
5. All logs

### Destroy Infrastructure

```bash
./destroy.sh
```

**⚠️ Warning**: This permanently deletes all AWS resources. Type 'yes' to confirm.

## 🔍 Troubleshooting

### Cannot Connect to Proxy

1. Check instance status:
   ```bash
   ./status.sh
   ```

2. View logs for errors:
   ```bash
   ./logs.sh
   ```

3. Verify security group allows your IP:
   ```bash
   curl https://ipinfo.io/ip  # Get your current IP
   ```

4. Test SSH connectivity:
   ```bash
   ssh -i output/socks-proxy-key.pem ubuntu@YOUR_PROXY_IP
   ```

### Authentication Fails

- Verify credentials in `terraform/terraform.tfvars`
- Check Dante logs: `./logs.sh`
- Restart Dante service:
  ```bash
  ssh -i output/socks-proxy-key.pem ubuntu@YOUR_PROXY_IP
  sudo systemctl restart danted
  ```

### Deployment Fails

1. Check AWS credentials:
   ```bash
   aws sts get-caller-identity
   ```

2. Verify IAM permissions (need EC2, VPC full access)

3. Check Terraform state:
   ```bash
   cd terraform
   terraform show
   ```

4. For partial deployment, destroy and retry:
   ```bash
   ./destroy.sh
   ./deploy.sh
   ```

### "Permission Denied" on Scripts

Make scripts executable:

```bash
chmod +x *.sh scripts/*.sh
```

## 💰 Cost Estimation

Approximate monthly costs (us-east-1):

| Resource | Cost |
|----------|------|
| EC2 t3.micro | ~$7-10/month |
| Elastic IP (while attached) | $0 |
| Data transfer (first 100GB free) | $0-variable |
| **Total** | **~$7-10/month** |

> **Note**: Costs may vary based on usage and AWS pricing changes.

## 🔒 Security Best Practices

1. **Restrict Access by IP**:
   - Edit `terraform/terraform.tfvars`
   - Set `allowed_ssh_cidr = "YOUR_IP/32"`
   - Set `allowed_socks_cidr = "YOUR_IP/32"`

2. **Use Strong Password**:
   - Minimum 12 characters
   - Mix of letters, numbers, symbols
   - Change default password immediately

3. **Regular Updates**:
   ```bash
   ssh -i output/socks-proxy-key.pem ubuntu@YOUR_PROXY_IP
   sudo apt update && sudo apt upgrade -y
   ```

4. **Monitor Usage**:
   - Run `./status.sh` regularly
   - Check `./logs.sh` for suspicious activity

5. **Secure Your SSH Key**:
   - Never commit `output/*.pem` files to git
   - Keep permissions at 400: `chmod 400 output/*.pem`

## 📁 Project Structure

```
.
├── deploy.sh                 # Master deployment script
├── status.sh                 # Check infrastructure status
├── logs.sh                   # View Dante and system logs
├── destroy.sh                # Destroy all infrastructure
├── README.md                 # This file
├── .env.example              # Environment variables template
├── .gitignore               # Git ignore rules
├── terraform/               # Terraform configuration
│   ├── main.tf              # Main infrastructure config
│   ├── variables.tf         # Input variables
│   ├── outputs.tf           # Output values
│   ├── user_data.sh         # EC2 initialization script
│   └── terraform.tfvars.example  # Variables template
├── scripts/                 # Helper scripts
│   ├── check_dependencies.sh      # Verify system dependencies
│   ├── setup_aws_credentials.sh   # Configure AWS access
│   ├── generate_ssh_key.sh        # Generate SSH key pair
│   └── test_connection.sh         # Test proxy connectivity
├── output/                  # Generated files (gitignored)
│   ├── socks-proxy-key.pem  # Private SSH key
│   └── socks-proxy-key.pub  # Public SSH key
└── docs/                    # Additional documentation
```

## 🤝 Contributing

This is a personal project, but suggestions and improvements are welcome!

## 📄 License

MIT License - Use at your own risk

## ⚠️ Disclaimer

- This proxy is for **personal use only**
- Ensure compliance with AWS Terms of Service
- Be aware of data transfer costs
- Monitor your AWS billing regularly
- You are responsible for securing your proxy
- Do not use for illegal activities

## 🆘 Support

If you encounter issues:

1. Check the [Troubleshooting](#-troubleshooting) section
2. Review logs: `./logs.sh`
3. Check AWS Console for resource status
4. Verify AWS billing/limits aren't blocking deployment

## 🔄 Updates and Maintenance

### Update Dante Configuration

1. SSH into instance:
   ```bash
   ssh -i output/socks-proxy-key.pem ubuntu@YOUR_PROXY_IP
   ```

2. Edit config:
   ```bash
   sudo nano /etc/danted.conf
   ```

3. Restart service:
   ```bash
   sudo systemctl restart danted
   ```

### Update System Packages

```bash
ssh -i output/socks-proxy-key.pem ubuntu@YOUR_PROXY_IP
sudo apt update && sudo apt upgrade -y
sudo reboot  # if kernel updated
```

### Change SOCKS Password

1. Edit `terraform/terraform.tfvars`
2. Update `socks_password`
3. Run:
   ```bash
   cd terraform
   terraform apply
   ```

## 📚 Additional Resources

- [Dante Documentation](https://www.inet.no/dante/)
- [AWS EC2 Documentation](https://docs.aws.amazon.com/ec2/)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [SOCKS Protocol](https://en.wikipedia.org/wiki/SOCKS)

## ✅ Verification Checklist

After deployment, verify:

- [ ] Instance is running: `./status.sh`
- [ ] Dante service is active: `./status.sh`
- [ ] Can SSH to instance: `ssh -i output/socks-proxy-key.pem ubuntu@IP`
- [ ] Proxy works: `curl -x socks5://user:pass@IP:1080 https://ipinfo.io`
- [ ] Connection info saved: `cat connection_info.txt`
- [ ] Browser configured and working
- [ ] AWS billing alerts configured (recommended)

---

**Happy Proxying! 🎉**

For questions or issues, review the logs and troubleshooting guide above.
