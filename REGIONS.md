# AWS Regions Guide for SOCKS5 Proxy

This deployment supports multiple AWS regions to optimize latency based on your geographic location.

## 🌍 Available Regions

### 1. us-east-1 (N. Virginia) - **East Coast**

**Best for:**
- New York City and surrounding areas
- Buffalo, NY
- Georgia (Atlanta)
- Florida
- Eastern United States
- Eastern Canada

**Coverage Areas:**
- NYC Metro Area
- Mid-Atlantic States
- Southeast US including Georgia/Atlanta
- New England

**Latency:**
- NYC: ~5-15ms
- Buffalo: ~15-25ms
- Atlanta/Georgia: ~10-20ms
- Boston: ~10-20ms
- Miami: ~15-25ms

**Data Centers:** Ashburn, Virginia area

---

### 2. us-west-1 (N. California) - **West Coast**

**Best for:**
- San Francisco Bay Area
- San Leandro, CA
- San Jose, CA
- Oakland, CA
- Sacramento, CA
- Northern California

**Coverage Areas:**
- Bay Area (San Francisco, Oakland, San Jose)
- Silicon Valley
- Northern California
- Western Nevada

**Latency:**
- San Francisco: ~5-15ms
- San Jose: ~5-15ms
- Oakland/San Leandro: ~5-10ms
- Sacramento: ~10-20ms
- Los Angeles: ~20-30ms (us-west-2 may be better)

**Data Centers:** Northern California (Bay Area vicinity)

---

### 3. us-west-2 (Oregon) - **Alternative West Coast**

**Best for:**
- Pacific Northwest
- Portland, OR
- Seattle, WA
- Western Canada (Vancouver, BC)
- Alternative for California

**Coverage Areas:**
- Oregon
- Washington State
- Idaho
- Montana
- British Columbia

**Latency:**
- Seattle: ~5-15ms
- Portland: ~5-15ms
- Vancouver: ~10-20ms
- Boise: ~15-25ms
- San Francisco: ~20-30ms

**Data Centers:** Oregon (Portland area)

---

## 📊 Region Comparison

| Region | Location | Best For | Approx. Latency (from target) |
|--------|----------|----------|------------------------------|
| **us-east-1** | N. Virginia | NYC, Buffalo, Georgia | 5-25ms |
| **us-west-1** | N. California | Bay Area, Leandro | 5-20ms |
| **us-west-2** | Oregon | Pacific NW, Seattle | 5-25ms |

## 🎯 Region Selection Guide

### Choose **us-east-1** if you are in:
- ✅ New York (NYC, Buffalo, Rochester, Syracuse)
- ✅ Georgia (Atlanta, Savannah, Augusta)
- ✅ East Coast states (Virginia, North Carolina, South Carolina, Florida)
- ✅ Mid-Atlantic (Pennsylvania, New Jersey, Delaware, Maryland)
- ✅ New England (Massachusetts, Connecticut, Rhode Island, Vermont, New Hampshire, Maine)

### Choose **us-west-1** if you are in:
- ✅ **San Francisco Bay Area**
- ✅ **San Leandro, CA** (optimal!)
- ✅ San Jose, Oakland, Berkeley, Palo Alto
- ✅ Sacramento area
- ✅ Northern California
- ✅ Central California (Fresno, Bakersfield)

### Choose **us-west-2** if you are in:
- ✅ Seattle, WA
- ✅ Portland, OR
- ✅ Spokane, WA
- ✅ Boise, ID
- ✅ Vancouver, BC (Canada)
- ✅ Pacific Northwest

## 💰 Cost Considerations

**All regions have similar costs:**
- EC2 t3.micro: ~$7-10/month (slight variations by region)
- Elastic IP: $0 (while attached to running instance)
- Data transfer: First 100GB free, then per-GB charges

**Price differences are typically minimal (<$1/month).**

## 🔄 Changing Regions

### Option 1: Deploy New Instance in Different Region
```bash
./deploy.sh
# Select different region when prompted
```

### Option 2: Destroy and Redeploy
```bash
./destroy.sh
./deploy.sh
# Select new region
```

**Note**: Each deployment creates resources in ONE region only. To have proxies in multiple regions, deploy multiple times with different configurations.

## 🚀 Multi-Region Strategy

If you need proxies in multiple regions:

1. **Deploy to first region:**
   ```bash
   ./deploy.sh
   # Choose us-east-1
   ```

2. **Rename deployment:**
   ```bash
   mv terraform/terraform.tfstate terraform/terraform-east.tfstate
   mv connection_info.txt connection_info_east.txt
   ```

3. **Deploy to second region:**
   ```bash
   ./deploy.sh
   # Choose us-west-1
   ```

**Better approach:** Create separate directories for each region:
```bash
# For East Coast
cp -r terraform terraform-east
cd terraform-east && terraform init
# Edit terraform.tfvars to set aws_region = "us-east-1"
terraform apply

# For West Coast
cp -r terraform terraform-west  
cd terraform-west && terraform init
# Edit terraform.tfvars to set aws_region = "us-west-1"
terraform apply
```

## 📡 Latency Testing

After deployment, test latency from your location:

```bash
# Get proxy IP
PROXY_IP=$(cd terraform && terraform output -raw proxy_public_ip)

# Test ping (requires ICMP enabled)
ping -c 5 $PROXY_IP

# Test HTTP latency
time curl -x socks5://user:pass@$PROXY_IP:1080 https://ipinfo.io
```

## 🔍 Region Availability

### How to check if a region is available:

```bash
aws ec2 describe-regions --output table
```

### Current supported regions in this deployment:
- ✅ us-east-1 (N. Virginia)
- ✅ us-west-1 (N. California)  
- ✅ us-west-2 (Oregon)

**Want to add more regions?** Edit `deploy.sh` and add your region to the selection menu.

## ❓ FAQ

**Q: Which region is fastest for me?**  
A: Choose the region geographically closest to your physical location.

**Q: Can I deploy to multiple regions at once?**  
A: Not with a single command, but you can deploy multiple times selecting different regions each time.

**Q: Does region affect cost significantly?**  
A: No, cost differences between us-east-1, us-west-1, and us-west-2 are minimal (~$1-2/month max).

**Q: Can I change regions after deployment?**  
A: Yes, destroy the current deployment and redeploy in a new region.

**Q: What about other AWS regions (Europe, Asia, etc.)?**  
A: This deployment is configured for US regions. You can manually edit terraform/variables.tf to add other regions, but this setup is optimized for NYC/Buffalo and California/Georgia.

**Q: I'm in Los Angeles - which region should I choose?**  
A: Either us-west-1 or us-west-2 will work. us-west-1 (N. California) is slightly closer.

**Q: I travel between coasts - what should I do?**  
A: Deploy proxies in both regions, or deploy in the region where you spend most time. Latency difference for SOCKS proxy is usually acceptable even cross-country.

## 🗺️ Geographic Region Map

```
┌─────────────────────────────────────────────────────┐
│                    United States                     │
│                                                      │
│    ┌──────────┐                     ┌─────────┐    │
│    │us-west-2 │                     │us-east-1│    │
│    │ Oregon   │                     │Virginia │    │
│    │ Seattle  │                     │   NYC   │    │
│    │ Portland │                     │ Buffalo │    │
│    └──────────┘                     │ Georgia │    │
│         │                           └─────────┘    │
│         │                                 │         │
│    ┌──────────┐                          │         │
│    │us-west-1 │                          │         │
│    │N.Calif.  │                          │         │
│    │   SF     │                          │         │
│    │ Leandro  │                          │         │
│    │ Bay Area │                          │         │
│    └──────────┘                          │         │
│                                          │         │
└─────────────────────────────────────────────────────┘
```

---

**For more information:** Check AWS Global Infrastructure at https://aws.amazon.com/about-aws/global-infrastructure/
