# GitHub Actions Deployment Guide

Deploy your SOCKS5 proxy from anywhere using GitHub Actions - perfect for mobile devices!

## 🚀 Quick Start

### 1. Push Code to GitHub

```bash
cd /home/nnadidan360/personal/aws
git init
git add .
git commit -m "Initial commit: AWS SOCKS5 Proxy"
git remote add origin https://github.com/YOUR_USERNAME/aws-socks5-proxy.git
git push -u origin main
```

### 2. Add AWS Credentials as Secrets

1. Go to your GitHub repository
2. Click **Settings** → **Secrets and variables** → **Actions**
3. Click **New repository secret**
4. Add these secrets:
   - Name: `AWS_ACCESS_KEY_ID`
     Value: Your AWS Access Key
   - Name: `AWS_SECRET_ACCESS_KEY`
     Value: Your AWS Secret Key

### 3. Deploy from Mobile or Desktop

#### On Desktop:
1. Go to your repository on GitHub
2. Click **Actions** tab
3. Select **Deploy SOCKS5 Proxy to AWS**
4. Click **Run workflow**
5. Fill in the form:
   - **Region**: Choose us-east-1, us-west-1, or us-west-2
   - **Username**: Your SOCKS5 username
   - **Password**: Your SOCKS5 password
   - **Restrict SSH**: Yes (recommended)
   - **Instance Type**: t3.micro (default)
6. Click **Run workflow** button

#### On Mobile (iOS/Android):
1. Open GitHub app or mobile browser
2. Navigate to your repository
3. Tap **Actions** tab
4. Tap **Deploy SOCKS5 Proxy to AWS**
5. Tap **Run workflow** dropdown
6. Fill in deployment options
7. Tap **Run workflow**

### 4. Monitor Deployment

- Deployment takes ~5-10 minutes
- Watch real-time progress in the workflow run
- Green checkmark = Success!
- Red X = Failed (check logs)

### 5. Get Connection Info

After successful deployment:

1. Click on the completed workflow run
2. Scroll down to **Artifacts** section
3. Download:
   - **connection-info** - Full proxy details
   - **ssh-key** - SSH key to access instance
   - **terraform-state** - For future management

## 📱 Mobile Screenshots Guide

### iPhone/Android GitHub App:

```
1. Tap menu (☰)
2. Tap "Actions"
3. Tap "Deploy SOCKS5 Proxy to AWS"
4. Tap "Run workflow" dropdown
5. Enter deployment details
6. Tap "Run workflow" button
7. Watch progress!
```

## 🎯 Workflow Features

### ✅ What It Does

1. **Checks out code** from your repo
2. **Sets up Terraform** (automatically)
3. **Configures AWS credentials** (from secrets)
4. **Generates SSH key** (saves as artifact)
5. **Creates infrastructure** (VPC, EC2, etc.)
6. **Installs Dante** (auto-configured)
7. **Tests connection** (verifies it works)
8. **Saves artifacts** (connection info, SSH key, state)

### 🔒 Security Features

- AWS credentials stored as GitHub secrets (encrypted)
- SSH key generated fresh each time
- Optional IP restriction
- SOCKS5 password never shown in logs
- Terraform state saved securely

### 📊 Real-Time Feedback

The workflow provides:
- ✓ Step-by-step progress
- ✓ Visual checkmarks for completed steps
- ✓ Detailed logs for debugging
- ✓ Summary with connection info
- ✓ Downloadable artifacts

## 🗑️ Destroying Infrastructure

### From Mobile or Desktop:

1. Go to **Actions** tab
2. Select **Destroy SOCKS5 Proxy**
3. Click **Run workflow**
4. Enter:
   - Type `DESTROY` to confirm
   - Select same region as deployment
5. Click **Run workflow**
6. Wait ~3-5 minutes

## 💡 Tips & Tricks

### For Mobile Users:

**Save Connection Info:**
- Download connection-info artifact
- Save to Files app (iOS) or Downloads (Android)
- Access anytime without GitHub

**Bookmark Actions Page:**
- Add Actions page to home screen
- Quick access to deploy/destroy

**Use GitHub Notifications:**
- Enable workflow notifications
- Get notified when deployment completes

### For Power Users:

**Multiple Deployments:**
```
Deploy multiple proxies in different regions:
1. Deploy to us-east-1
2. Download artifacts before next deployment
3. Deploy to us-west-1
4. Each deployment is independent
```

**Scheduled Deployments:**
```yaml
# Add to workflow file:
on:
  schedule:
    - cron: '0 0 * * 1'  # Every Monday at midnight
```

**Terraform State Management:**
```
- Download terraform-state artifact
- Keep it safe for future updates
- Upload if making changes to existing deployment
```

## 🔧 Customization

### Change Instance Type

In workflow form, select:
- `t3.micro` - $7-10/month (default)
- `t3.small` - $15-20/month (better performance)
- `t3.medium` - $30-40/month (high traffic)

### Add More Regions

Edit `.github/workflows/deploy-socks-proxy.yml`:

```yaml
region:
  type: choice
  options:
    - us-east-1
    - us-west-1
    - us-west-2
    - eu-west-1    # Add this
    - ap-southeast-1  # Add this
```

### Auto-Destroy After 24 Hours

Add this job to workflow:

```yaml
schedule-destroy:
  needs: deploy
  runs-on: ubuntu-latest
  steps:
    - name: Wait 24 hours
      run: sleep 86400
    - name: Trigger destroy
      # Destroy logic here
```

## 🐛 Troubleshooting

### Deployment Fails at "Terraform Apply"

**Possible Causes:**
1. AWS credentials invalid
2. Insufficient IAM permissions
3. Region limit reached

**Solution:**
- Check AWS credentials in Secrets
- Verify IAM user has EC2/VPC permissions
- Try different region

### "No Artifacts" After Deployment

**Cause:** Workflow didn't complete successfully

**Solution:**
- Check workflow logs for errors
- Re-run the workflow
- Artifacts only saved on success

### Proxy Not Working After Deployment

**Cause:** Dante still installing (takes 60-90 seconds)

**Solution:**
- Wait 2 minutes after deployment
- Download SSH key artifact
- SSH into instance: `ssh -i ssh-key.pem ubuntu@IP`
- Check logs: `sudo journalctl -u danted`

### Mobile App Not Showing Actions Tab

**Solution:**
- Update GitHub mobile app
- Or use mobile browser: github.com
- Actions must be enabled in repo settings

## 📊 Workflow Comparison

| Feature | Local Deployment | GitHub Actions |
|---------|-----------------|----------------|
| **Device** | Computer only | Any device |
| **Dependencies** | Terraform, AWS CLI | None |
| **Speed** | 5-7 minutes | 5-10 minutes |
| **Logs** | Local terminal | GitHub UI |
| **State Storage** | Local file | Artifact |
| **Mobile Support** | ❌ No | ✅ Yes |
| **Cost** | Free | Free (2000 min/month) |

## 🎓 Advanced Usage

### Deploy from API

```bash
# Using GitHub CLI (gh)
gh workflow run deploy-socks-proxy.yml \
  -f region=us-west-1 \
  -f socks_username=myuser \
  -f socks_password=mypass \
  -f restrict_ssh_to_my_ip=true \
  -f instance_type=t3.micro
```

### Deploy from Webhook

```bash
curl -X POST \
  -H "Authorization: token YOUR_GITHUB_TOKEN" \
  -H "Accept: application/vnd.github.v3+json" \
  https://api.github.com/repos/YOUR_USERNAME/REPO/actions/workflows/deploy-socks-proxy.yml/dispatches \
  -d '{"ref":"main","inputs":{"region":"us-east-1","socks_username":"user","socks_password":"pass"}}'
```

## 🔐 Security Best Practices

1. **Never commit AWS credentials** to repo
2. **Use repository secrets** for sensitive data
3. **Enable branch protection** on main branch
4. **Review workflow runs** regularly
5. **Rotate AWS credentials** periodically
6. **Use private repository** if possible
7. **Enable 2FA** on GitHub account

## 📱 Mobile-Optimized Workflow

The workflow is designed for mobile:
- ✅ Simple form inputs (dropdowns, checkboxes)
- ✅ Clear step names
- ✅ Emoji indicators for quick scanning
- ✅ Downloadable artifacts
- ✅ Summary page with key info
- ✅ No manual steps required

## ❓ FAQ

**Q: Can I deploy from my phone?**  
A: Yes! Use GitHub mobile app or mobile browser.

**Q: How much does GitHub Actions cost?**  
A: Free for public repos. Private repos get 2000 minutes/month free.

**Q: Where are my AWS credentials stored?**  
A: Encrypted in GitHub Secrets. Never visible in logs.

**Q: Can I deploy multiple proxies?**  
A: Yes! Run the workflow multiple times with different regions.

**Q: How do I update an existing deployment?**  
A: Destroy the old one and deploy a new one.

**Q: What if I lose my SSH key?**  
A: Download it from workflow artifacts (available 90 days).

**Q: Can I schedule automatic deployments?**  
A: Yes, add a cron schedule to the workflow.

**Q: Does this work with GitHub Free?**  
A: Yes! 2000 minutes/month is plenty for deployments.

## 🆘 Support

### Get Help:
1. Check workflow logs in Actions tab
2. Review troubleshooting section above
3. Check AWS console for resource status
4. Download artifacts to debug locally

### Report Issues:
- Open an issue on GitHub repository
- Include workflow run URL
- Include error logs (redact sensitive info)

---

## 🎉 You're Ready!

1. Push code to GitHub
2. Add AWS secrets
3. Run workflow from phone
4. Get proxy in 10 minutes

**Happy Mobile Deploying! 📱✨**
