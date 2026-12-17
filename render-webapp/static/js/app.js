// WebSocket connection for real-time deployment updates
let ws = null;

function connectWebSocket(deploymentId) {
    const protocol = window.location.protocol === 'https:' ? 'wss:' : 'ws:';
    const wsUrl = `${protocol}//${window.location.host}/ws/${deploymentId}`;
    
    ws = new WebSocket(wsUrl);
    
    ws.onmessage = function(event) {
        const data = JSON.parse(event.data);
        updateProgress(data);
    };
    
    ws.onerror = function(error) {
        console.error('WebSocket error:', error);
    };
    
    ws.onclose = function() {
        console.log('WebSocket connection closed');
    };
}

function updateProgress(data) {
    const progressDiv = document.getElementById('progress');
    const statusDiv = document.getElementById('status');
    
    if (progressDiv && data.progress) {
        progressDiv.style.width = data.progress + '%';
        progressDiv.textContent = data.progress + '%';
    }
    
    if (statusDiv && data.message) {
        const messageP = document.createElement('p');
        messageP.textContent = `[${new Date().toLocaleTimeString()}] ${data.message}`;
        statusDiv.appendChild(messageP);
        statusDiv.scrollTop = statusDiv.scrollHeight;
    }
    
    if (data.status === 'completed' || data.status === 'failed') {
        if (ws) {
            ws.close();
        }
        
        // Reload deployment list after completion
        setTimeout(() => {
            window.location.reload();
        }, 2000);
    }
}

// Auto-connect WebSocket if deployment ID exists in URL
document.addEventListener('DOMContentLoaded', function() {
    const urlParams = new URLSearchParams(window.location.search);
    const deploymentId = urlParams.get('deployment_id');
    
    if (deploymentId) {
        connectWebSocket(deploymentId);
    }
});
