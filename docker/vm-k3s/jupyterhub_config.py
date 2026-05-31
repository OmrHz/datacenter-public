c.JupyterHub.ip = '0.0.0.0'
c.JupyterHub.port = 8000

c.JupyterHub.hub_ip = '0.0.0.0'
c.JupyterHub.hub_port = 8081

# PAM authentication (users systeme)
c.JupyterHub.authenticator_class = 'jupyterhub.auth.PAMAuthenticator'
c.PAMAuthenticator.allowed_users = {'student', 'teacher'}
c.PAMAuthenticator.admin_users = {'teacher'}

# Spawner
c.JupyterHub.spawner_class = 'jupyterhub.spawner.LocalProcessSpawner'

# Logs
c.JupyterHub.log_level = 'INFO'
