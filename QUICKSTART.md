# Quick Start Guide

## One-Command Deployment

```bash
./deploy.sh
```

## What You'll Be Asked

1. **AWS Region**: Choose us-east-1 (East Coast), us-west-1 (California), or us-west-2 (Oregon)
2. **SOCKS Username**: Choose a username (default: proxyuser)
3. **SOCKS Password**: Create a secure password
4. **IP Restriction**: Whether to restrict SSH to your current IP (recommended: yes)
5. **Confirm Deployment**: Type 'yes' to proceed

## After Deployment

Connection details will be saved to `connection_info.txt`

### Test Your Proxy

```bash
# Replace with your actual credentials and IP
curl -x socks5://username:password@YOUR_IP:1080 https://ipinfo.io
```

## Common Commands

```bash
./status.sh    # Check if everything is running
./logs.sh      # View Dante logs
./destroy.sh   # Delete everything
```

## Firefox Setup (Quick)

1. Settings → Network Settings
2. Manual proxy configuration
3. SOCKS Host: `YOUR_IP`
4. Port: `1080`
5. SOCKS v5: ✓
6. Proxy DNS: ✓

## Costs

~$7-10/month for t3.micro instance

## Need Help?

See full README.md for detailed instructions and troubleshooting.
