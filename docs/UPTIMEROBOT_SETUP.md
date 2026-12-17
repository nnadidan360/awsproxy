# UptimeRobot Setup Guide

This guide shows you how to set up UptimeRobot to keep your Render web app alive and prevent cold starts.

## Why UptimeRobot?

Render's free tier puts your app to sleep after 15 minutes of inactivity, causing:
- 50+ second cold start delays
- Deployment timeouts
- Poor mobile experience

UptimeRobot pings your app every 5 minutes to keep it active.

## Setup Steps

### 1. Create UptimeRobot Account

1. Go to [https://uptimerobot.com](https://uptimerobot.com)
2. Click "Register for FREE"
3. Sign up with your email
4. Verify your email address

### 2. Add Your Render App

1. Log in to UptimeRobot dashboard
2. Click "+ Add New Monitor"
3. Configure the monitor:

   ```
   Monitor Type: HTTP(s)
   Friendly Name: AWS SOCKS5 Proxy Manager
   URL (or IP): https://your-app-name.onrender.com/health
   Monitoring Interval: 5 minutes
   ```

4. Click "Create Monitor"

### 3. Find Your Render URL

If you don't know your Render URL:

1. Go to [https://dashboard.render.com](https://dashboard.render.com)
2. Click on your "aws-proxy-manager" service
3. Copy the URL shown at the top (e.g., `https://aws-proxy-manager-xyz.onrender.com`)
4. Append `/health` to it

### 4. Test the Monitor

1. In UptimeRobot, your monitor should show "Up" status (green)
2. Visit your Render URL in a browser to confirm it's working
3. Check the "/health" endpoint returns: `{"status": "healthy"}`

## Monitor Settings

**Recommended Configuration:**

- **Monitoring Interval**: 5 minutes (maximum frequency on free tier)
- **Monitor Timeout**: 30 seconds
- **Alert Contacts**: Add your email to get notified if the app goes down

## Free Tier Limits

UptimeRobot free tier includes:
- ✅ Up to 50 monitors
- ✅ 5-minute intervals
- ✅ Email alerts
- ✅ Public status pages

This is perfect for keeping your Render app alive!

## Verification

After setup, verify UptimeRobot is working:

1. Wait 5-10 minutes
2. Check your Render logs:
   ```
   Dashboard → Your Service → Logs
   ```
3. You should see GET requests to `/health` every 5 minutes:
   ```
   GET /health 200 - - ms
   ```

## Troubleshooting

### Monitor Shows "Down"

**Check:**
- Is your Render service running?
- Is the URL correct (should end with `/health`)?
- Did you deploy the app with the health endpoint?

**Fix:**
- Visit your Render URL directly
- Check Render logs for errors
- Verify the `/health` route exists in app.py

### App Still Going to Sleep

**Possible causes:**
- Monitor interval is too long (should be 5 min)
- UptimeRobot requests are being blocked
- Render service is paused manually

**Fix:**
- Confirm monitor interval is 5 minutes
- Check Render logs show UptimeRobot requests
- Unpause your service in Render dashboard

### Cold Starts Still Happening

Even with UptimeRobot, you may experience cold starts:
- During first deployment
- After manual service stop/restart
- During Render platform maintenance

This is normal. UptimeRobot only prevents *inactivity* cold starts.

## Alternative: Render Cron Jobs

If UptimeRobot doesn't work for you, consider Render's built-in cron jobs:

Add to `render.yaml`:
```yaml
- type: cron
  name: keep-alive
  env: docker
  schedule: "*/5 * * * *"
  dockerCommand: curl https://your-app-name.onrender.com/health
```

**Note:** Cron jobs on Render free tier have limitations and may not prevent sleep as reliably as UptimeRobot.

## Best Practices

1. **Monitor the health endpoint** - Don't ping the homepage, use `/health`
2. **Set email alerts** - Get notified if the app actually goes down
3. **Check logs weekly** - Verify UptimeRobot requests are coming through
4. **Don't over-ping** - 5 minutes is sufficient, more frequent pings won't help

## Status Page (Optional)

UptimeRobot offers free public status pages:

1. Go to UptimeRobot dashboard
2. Create a status page
3. Add your monitor to it
4. Share the URL with users

This shows real-time uptime statistics for your proxy service.

---

**Questions?** Check the main README.md or Render app documentation.
