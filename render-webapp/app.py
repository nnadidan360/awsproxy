"""
AWS SOCKS5 Proxy Deployment Web Interface
Flask application with Celery task queue for async deployments
"""
import os
import json
from datetime import datetime
from flask import Flask, render_template, request, jsonify, session
from flask_socketio import SocketIO, emit
from flask_sqlalchemy import SQLAlchemy
from werkzeug.security import generate_password_hash, check_password_hash
import secrets

# Initialize Flask app
app = Flask(__name__)
app.config['SECRET_KEY'] = os.environ.get('SECRET_KEY', secrets.token_hex(32))
app.config['SQLALCHEMY_DATABASE_URI'] = os.environ.get('DATABASE_URL', 'sqlite:///deployments.db')
app.config['SQLALCHEMY_TRACK_MODIFICATIONS'] = False

# Initialize extensions
db = SQLAlchemy(app)
socketio = SocketIO(app, cors_allowed_origins="*", message_queue=os.environ.get('REDIS_URL'))

# Database Models
class AWSCredential(db.Model):
    """Store AWS credentials"""
    id = db.Column(db.Integer, primary_key=True)
    name = db.Column(db.String(100), nullable=False, unique=True)
    access_key_id = db.Column(db.String(500), nullable=False)  # Will be encrypted
    secret_access_key = db.Column(db.String(500), nullable=False)  # Will be encrypted
    region = db.Column(db.String(50), default='us-east-1')
    created_at = db.Column(db.DateTime, default=datetime.utcnow)
    is_active = db.Column(db.Boolean, default=True)

class Deployment(db.Model):
    """Track deployments"""
    id = db.Column(db.Integer, primary_key=True)
    task_id = db.Column(db.String(200), unique=True)
    region = db.Column(db.String(50), nullable=False)
    instance_type = db.Column(db.String(50), default='t3.micro')
    socks_username = db.Column(db.String(100))
    status = db.Column(db.String(50), default='pending')  # pending, deploying, completed, failed, destroyed
    proxy_ip = db.Column(db.String(50))
    instance_id = db.Column(db.String(100))
    created_at = db.Column(db.DateTime, default=datetime.utcnow)
    completed_at = db.Column(db.DateTime)
    error_message = db.Column(db.Text)
    logs = db.Column(db.Text)

# Create tables
with app.app_context():
    db.create_all()

# Routes
@app.route('/')
def index():
    """Main page"""
    deployments = Deployment.query.order_by(Deployment.created_at.desc()).limit(10).all()
    credentials = AWSCredential.query.filter_by(is_active=True).all()
    return render_template('index.html', 
                         deployments=deployments,
                         credentials=credentials)

@app.route('/credentials')
def credentials_page():
    """Credentials management page"""
    credentials = AWSCredential.query.all()
    return render_template('credentials.html', credentials=credentials)

@app.route('/api/credentials', methods=['GET', 'POST', 'DELETE'])
def manage_credentials():
    """Manage AWS credentials"""
    if request.method == 'GET':
        credentials = AWSCredential.query.filter_by(is_active=True).all()
        return jsonify([{
            'id': c.id,
            'name': c.name,
            'region': c.region,
            'created_at': c.created_at.isoformat()
        } for c in credentials])
    
    elif request.method == 'POST':
        data = request.json
        
        # Simple encryption (in production, use proper encryption like Fernet)
        from cryptography.fernet import Fernet
        key = os.environ.get('ENCRYPTION_KEY', Fernet.generate_key())
        f = Fernet(key)
        
        credential = AWSCredential(
            name=data['name'],
            access_key_id=f.encrypt(data['access_key_id'].encode()).decode(),
            secret_access_key=f.encrypt(data['secret_access_key'].encode()).decode(),
            region=data.get('region', 'us-east-1')
        )
        
        db.session.add(credential)
        db.session.commit()
        
        return jsonify({'success': True, 'id': credential.id})
    
    elif request.method == 'DELETE':
        cred_id = request.json.get('id')
        credential = AWSCredential.query.get(cred_id)
        if credential:
            credential.is_active = False
            db.session.commit()
            return jsonify({'success': True})
        return jsonify({'success': False, 'error': 'Not found'}), 404

@app.route('/api/deploy', methods=['POST'])
def deploy():
    """Start deployment"""
    data = request.json
    
    # Create deployment record
    deployment = Deployment(
        region=data['region'],
        instance_type=data.get('instance_type', 't3.micro'),
        socks_username=data['socks_username'],
        status='pending'
    )
    db.session.add(deployment)
    db.session.commit()
    
    # Start Celery task
    from tasks import deploy_proxy
    task = deploy_proxy.delay(
        deployment_id=deployment.id,
        region=data['region'],
        socks_username=data['socks_username'],
        socks_password=data['socks_password'],
        instance_type=data.get('instance_type', 't3.micro'),
        credential_id=data.get('credential_id')
    )
    
    deployment.task_id = task.id
    db.session.commit()
    
    return jsonify({
        'success': True,
        'deployment_id': deployment.id,
        'task_id': task.id
    })

@app.route('/api/deployments/<int:deployment_id>')
def get_deployment(deployment_id):
    """Get deployment status"""
    deployment = Deployment.query.get_or_404(deployment_id)
    return jsonify({
        'id': deployment.id,
        'status': deployment.status,
        'region': deployment.region,
        'proxy_ip': deployment.proxy_ip,
        'instance_id': deployment.instance_id,
        'created_at': deployment.created_at.isoformat(),
        'completed_at': deployment.completed_at.isoformat() if deployment.completed_at else None,
        'error_message': deployment.error_message,
        'logs': deployment.logs
    })

@app.route('/api/deployments/<int:deployment_id>/destroy', methods=['POST'])
def destroy_deployment(deployment_id):
    """Destroy a deployment"""
    deployment = Deployment.query.get_or_404(deployment_id)
    
    from tasks import destroy_proxy
    task = destroy_proxy.delay(deployment_id=deployment_id)
    
    deployment.status = 'destroying'
    db.session.commit()
    
    return jsonify({'success': True, 'task_id': task.id})

@app.route('/health')
def health():
    """Health check endpoint for Render"""
    return jsonify({
        'status': 'healthy',
        'timestamp': datetime.utcnow().isoformat()
    })

@app.route('/keep-alive')
def keep_alive():
    """Endpoint for UptimeRobot to ping"""
    return jsonify({
        'status': 'alive',
        'deployments_count': Deployment.query.count(),
        'active_deployments': Deployment.query.filter(
            Deployment.status.in_(['pending', 'deploying'])
        ).count()
    })

# WebSocket events
@socketio.on('connect')
def handle_connect():
    """Handle client connection"""
    emit('connected', {'data': 'Connected to deployment server'})

@socketio.on('subscribe_deployment')
def handle_subscribe(data):
    """Subscribe to deployment updates"""
    deployment_id = data.get('deployment_id')
    # Join room for this deployment
    from flask_socketio import join_room
    join_room(f'deployment_{deployment_id}')
    emit('subscribed', {'deployment_id': deployment_id})

# Error handlers
@app.errorhandler(404)
def not_found(error):
    return render_template('404.html'), 404

@app.errorhandler(500)
def internal_error(error):
    return render_template('500.html'), 500

if __name__ == '__main__':
    # For development
    socketio.run(app, debug=True, host='0.0.0.0', port=5000)
