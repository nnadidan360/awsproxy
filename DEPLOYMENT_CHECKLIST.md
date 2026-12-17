# Deployment Checklist

Use this checklist to ensure successful deployment of your AWS SOCKS5 proxy.

## Pre-Deployment

- [ ] **AWS Account** - Have an active AWS account
- [ ] **IAM Access** - Have AWS Access Key ID and Secret Access Key ready
- [ ] **IAM Permissions** - Ensure account has EC2 and VPC permissions
- [ ] **Budget Alert** - Set up AWS billing alerts (recommended)
- [ ] **Region** - Confirm us-east-1 is acceptable (or modify in terraform/variables.tf)

## Initial Setup

- [ ] **Navigate to Directory**
  ```bash
  cd /home/nnadidan360/personal/aws
  ```

- [ ] **Review Documentation**
  - [ ] Read QUICKSTART.md for overview
  - [ ] Review README.md for detailed info
  - [ ] Check .env.example for configuration options

- [ ] **Prepare Credentials**
  - [ ] Decide on SOCKS username
  - [ ] Create strong SOCKS password (12+ characters)
  - [ ] Have AWS credentials ready

## Deployment

- [ ] **Run Deployment Script**
  ```bash
  ./deploy.sh
  ```

- [ ] **Follow Prompts**
  - [ ] Confirm dependencies are met
  - [ ] Configure AWS credentials when prompted
  - [ ] Provide SOCKS username/password
  - [ ] Choose IP restriction option
  - [ ] Review Terraform plan
  - [ ] Type 'yes' to confirm deployment

- [ ] **Wait for Completion** (~5-10 minutes)
  - [ ] AWS resources created
  - [ ] EC2 instance launched
  - [ ] Dante installed
  - [ ] Tests passed

## Post-Deployment

- [ ] **Save Connection Information**
  - [ ] Review `connection_info.txt`
  - [ ] Note down proxy IP address
  - [ ] Save username/password securely

- [ ] **Verify Deployment**
  ```bash
  ./status.sh
  ```
  - [ ] Instance is running
  - [ ] Dante service is active

- [ ] **Test Proxy**
  ```bash
  curl -x socks5://user:pass@IP:1080 https://ipinfo.io
  ```
  - [ ] Returns your proxy's IP address

- [ ] **Configure Client** (choose one or more)
  - [ ] Browser (Firefox/Chrome)
  - [ ] System-wide proxy
  - [ ] Application-specific

## Security Hardening (Recommended)

- [ ] **IP Whitelisting**
  - [ ] Edit `terraform/terraform.tfvars`
  - [ ] Set `allowed_ssh_cidr` to your IP/32
  - [ ] Set `allowed_socks_cidr` to your IP/32
  - [ ] Run `cd terraform && terraform apply`

- [ ] **Change Default Password**
  - [ ] Use strong, unique password
  - [ ] Store in password manager

- [ ] **Enable System Updates**
  ```bash
  ssh -i output/socks-proxy-key.pem ubuntu@IP
  sudo apt update && sudo apt upgrade -y
  ```

- [ ] **Setup Monitoring**
  - [ ] Configure AWS CloudWatch (optional)
  - [ ] Set billing alerts
  - [ ] Schedule regular status checks

## Maintenance Tasks

### Weekly
- [ ] Check status: `./status.sh`
- [ ] Review logs: `./logs.sh`

### Monthly
- [ ] Update system packages via SSH
- [ ] Review AWS billing
- [ ] Verify backup of connection info

### As Needed
- [ ] Check Dante logs for issues
- [ ] Restart service if needed
- [ ] Update Terraform config for changes

## Troubleshooting Quick Reference

| Issue | Solution |
|-------|----------|
| Cannot SSH | Check security group allows your IP |
| Proxy auth fails | Verify username/password in terraform.tfvars |
| Service not running | SSH and run `sudo systemctl restart danted` |
| High AWS bill | Check data transfer usage, consider limiting |
| Lost connection info | Review `connection_info.txt` or run `terraform output` |

## Cleanup (When Done)

- [ ] **Backup Important Data**
  - [ ] Save connection_info.txt (if needed)
  - [ ] Export any logs or configs

- [ ] **Destroy Infrastructure**
  ```bash
  ./destroy.sh
  ```
  - [ ] Type 'yes' to confirm
  - [ ] Verify all resources deleted in AWS Console

- [ ] **Optional: Remove Local Files**
  ```bash
  rm -rf output/ .env connection_info.txt
  cd terraform && rm -rf .terraform* terraform.tfstate*
  ```

## Emergency Contacts

- **AWS Support**: https://console.aws.amazon.com/support/
- **Dante Documentation**: https://www.inet.no/dante/doc/
- **Terraform AWS Provider**: https://registry.terraform.io/providers/hashicorp/aws/

## Notes

- Keep your private key (`output/socks-proxy-key.pem`) secure
- Never commit credentials to git
- Monitor AWS billing regularly
- Update system packages monthly
- Review security groups periodically

---

**Deployment Date**: _______________  
**Proxy IP**: _______________  
**Instance ID**: _______________  
**Monthly Cost Estimate**: $7-10  
**Next Review Date**: _______________
