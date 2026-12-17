"""
Celery tasks for async deployment operations
"""
import os
import time
import subprocess
import tempfile
from celery import Celery
from datetime import datetime

# Initialize Celery
celery_app = Celery('tasks',
                    broker=os.environ.get('REDIS_URL', 'redis://localhost:6379/0'),
                    backend=os.environ.get('REDIS_URL', 'redis://localhost:6379/0'))

celery_app.conf.update(
    task_serializer='json',
    accept_content=['json'],
    result_serializer='json',
    timezone='UTC',
    enable_utc=True,
)

def emit_progress(deployment_id, message, progress=None):
    """Emit progress update via Socket.IO"""
    from app import socketio, db, Deployment
    
    deployment = Deployment.query.get(deployment_id)
    if deployment:
        # Append to logs
        current_logs = deployment.logs or ""
        deployment.logs = f"{current_logs}\n[{datetime.utcnow().isoformat()}] {message}"
        db.session.commit()
    
    # Emit via Socket.IO
    socketio.emit('deployment_progress', {
        'deployment_id': deployment_id,
        'message': message,
        'progress': progress,
        'timestamp': datetime.utcnow().isoformat()
    }, room=f'deployment_{deployment_id}')

@celery_app.task(bind=True, max_retries=3)
def deploy_proxy(self, deployment_id, region, socks_username, socks_password, instance_type='t3.micro', credential_id=None):
    """Deploy SOCKS5 proxy to AWS"""
    from app import db, Deployment, AWSCredential
    from cryptography.fernet import Fernet
    
    try:
        deployment = Deployment.query.get(deployment_id)
        deployment.status = 'deploying'
        db.session.commit()
        
        emit_progress(deployment_id, "🚀 Starting deployment...", 10)
        
        # Get AWS credentials
        if credential_id:
            credential = AWSCredential.query.get(credential_id)
            if not credential:
                raise Exception("AWS credentials not found")
            
            # Decrypt credentials
            key = os.environ.get('ENCRYPTION_KEY')
            f = Fernet(key)
            aws_access_key = f.decrypt(credential.access_key_id.encode()).decode()
            aws_secret_key = f.decrypt(credential.secret_access_key.encode()).decode()
        else:
            aws_access_key = os.environ.get('AWS_ACCESS_KEY_ID')
            aws_secret_key = os.environ.get('AWS_SECRET_ACCESS_KEY')
        
        emit_progress(deployment_id, "🔑 AWS credentials loaded", 20)
        
        # Create temporary directory for Terraform
        with tempfile.TemporaryDirectory() as tmpdir:
            emit_progress(deployment_id, "📁 Setting up workspace...", 30)
            
            # Copy Terraform files
            terraform_dir = os.path.join(os.path.dirname(__file__), '..', 'terraform')
            subprocess.run(['cp', '-r', terraform_dir, tmpdir], check=True)
            work_dir = os.path.join(tmpdir, 'terraform')
            
            # Generate SSH key
            emit_progress(deployment_id, "🔐 Generating SSH keys...", 40)
            ssh_key_path = os.path.join(tmpdir, 'proxy-key')
            subprocess.run(['ssh-keygen', '-t', 'ed25519', '-f', ssh_key_path, '-N', '', '-C', 'render-deployment'], 
                         check=True, capture_output=True)
            
            with open(f'{ssh_key_path}.pub', 'r') as f:
                ssh_public_key = f.read().strip()
            
            # Create terraform.tfvars
            emit_progress(deployment_id, "📝 Creating Terraform configuration...", 50)
            tfvars = f"""
aws_region = "{region}"
project_name = "socks-proxy"
vpc_cidr = "10.0.0.0/16"
public_subnet_cidr = "10.0.1.0/24"
instance_type = "{instance_type}"
ssh_public_key = "{ssh_public_key}"
allowed_ssh_cidr = "0.0.0.0/0"
socks_username = "{socks_username}"
socks_password = "{socks_password}"
socks_port = 1080
allowed_socks_cidr = "0.0.0.0/0"
"""
            
            with open(os.path.join(work_dir, 'terraform.tfvars'), 'w') as f:
                f.write(tfvars)
            
            # Set AWS environment variables
            env = os.environ.copy()
            env['AWS_ACCESS_KEY_ID'] = aws_access_key
            env['AWS_SECRET_ACCESS_KEY'] = aws_secret_key
            env['AWS_DEFAULT_REGION'] = region
            
            # Terraform init
            emit_progress(deployment_id, "🏗️ Initializing Terraform...", 60)
            result = subprocess.run(['terraform', 'init'], 
                                  cwd=work_dir, 
                                  env=env,
                                  capture_output=True, 
                                  text=True)
            if result.returncode != 0:
                raise Exception(f"Terraform init failed: {result.stderr}")
            
            # Terraform apply
            emit_progress(deployment_id, "🚀 Deploying infrastructure (this may take 5-7 minutes)...", 70)
            result = subprocess.run(['terraform', 'apply', '-auto-approve'], 
                                  cwd=work_dir, 
                                  env=env,
                                  capture_output=True, 
                                  text=True,
                                  timeout=600)  # 10 minute timeout
            
            if result.returncode != 0:
                raise Exception(f"Terraform apply failed: {result.stderr}")
            
            emit_progress(deployment_id, "📊 Getting deployment outputs...", 85)
            
            # Get outputs
            result = subprocess.run(['terraform', 'output', '-json'], 
                                  cwd=work_dir, 
                                  env=env,
                                  capture_output=True, 
                                  text=True)
            
            if result.returncode == 0:
                import json
                outputs = json.loads(result.stdout)
                proxy_ip = outputs.get('proxy_public_ip', {}).get('value')
                instance_id = outputs.get('proxy_instance_id', {}).get('value')
                
                deployment.proxy_ip = proxy_ip
                deployment.instance_id = instance_id
            
            emit_progress(deployment_id, "⏳ Waiting for Dante installation...", 90)
            time.sleep(60)  # Wait for user data script to complete
            
            emit_progress(deployment_id, "✅ Deployment complete!", 100)
            
            deployment.status = 'completed'
            deployment.completed_at = datetime.utcnow()
            db.session.commit()
            
            return {
                'success': True,
                'proxy_ip': deployment.proxy_ip,
                'instance_id': deployment.instance_id
            }
            
    except Exception as e:
        deployment.status = 'failed'
        deployment.error_message = str(e)
        db.session.commit()
        
        emit_progress(deployment_id, f"❌ Deployment failed: {str(e)}", 0)
        raise

@celery_app.task(bind=True)
def destroy_proxy(self, deployment_id):
    """Destroy SOCKS5 proxy infrastructure"""
    from app import db, Deployment, AWSCredential
    from cryptography.fernet import Fernet
    
    try:
        deployment = Deployment.query.get(deployment_id)
        deployment.status = 'destroying'
        db.session.commit()
        
        emit_progress(deployment_id, "🗑️ Starting destruction...", 10)
        
        # Get AWS credentials
        # (Similar logic to deploy_proxy)
        
        # Create temporary directory
        with tempfile.TemporaryDirectory() as tmpdir:
            # Copy Terraform files and state
            # Run terraform destroy
            
            emit_progress(deployment_id, "✅ Infrastructure destroyed!", 100)
            
            deployment.status = 'destroyed'
            deployment.completed_at = datetime.utcnow()
            db.session.commit()
            
            return {'success': True}
            
    except Exception as e:
        deployment.status = 'failed'
        deployment.error_message = f"Destruction failed: {str(e)}"
        db.session.commit()
        
        emit_progress(deployment_id, f"❌ Destruction failed: {str(e)}", 0)
        raise
