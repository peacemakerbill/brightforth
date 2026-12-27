svcs = [('auth',9101,True,'768Mi'),('social',9102,True,'1536Mi'),('messenger',9103,True,'768Mi'),('funding',9104,False,'768Mi'),
        ('wallet',9105,False,'1024Mi'),('ai',9106,False,'768Mi'),('c2b-hakikisha',9110,False,'768Mi')]
def env(k,v): return f'            - {{name: {k}, value: "{v}"}}\n'
for name, port, files, limit in svcs:
    e = ''.join(env(k,v) for k,v in [('AUTH_SERVICE_URL','http://auth:9101'),('SOCIAL_SERVICE_URL','http://social:9102'),
        ('MESSENGER_SERVICE_URL','http://messenger:9103'),('FUNDING_SERVICE_URL','http://funding:9104'),('WALLET_SERVICE_URL','http://wallet:9105')])
    mounts = f'            - {{name: env, mountPath: /app/.env, subPath: .env, readOnly: true}}\n            - {{name: tmp, mountPath: /tmp}}\n'
    vols = f'        - name: env\n          secret: {{secretName: {name}-env, defaultMode: 0440}}\n        - {{name: tmp, emptyDir: {{}}}}\n'
    pvc = ''
    if files:
        e += env('STORAGE_MODE','LOCAL') + env('STORAGE_ROOT','/data/files') + env('STORAGE_ALLOWED_ROOTS','/data/files')
        mounts += '            - {name: files, mountPath: /data/files}\n'
        vols += f'        - name: files\n          persistentVolumeClaim: {{claimName: {name}-files}}\n'
        pvc = f'''---
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: {name}-files
spec:
  accessModes: [ReadWriteOnce]
  resources:
    requests: {{storage: 10Gi}}
'''
    if name == 'auth':
        e += env('KYC_KEYRING_FILE','/data/files/.kyc-keyring')
        mounts += '            - {name: firebase, mountPath: /app/secrets, readOnly: true}\n'
        vols += '        - name: firebase\n          secret: {secretName: auth-firebase, optional: true, defaultMode: 0440}\n'
    if name == 'messenger':
        e += env('CALLS_RECORDINGS_DIR','/data/files/recordings') + env('LIVEKIT_API_URL','http://livekit:7880')
    if name == 'social':
        e += env('VIDEO_WORK_DIR','/tmp/brightforth-video')
    open(f'base/{name}.yaml','w').write(f'''apiVersion: apps/v1
kind: Deployment
metadata:
  name: {name}
  labels: {{app: {name}}}
spec:
  # One copy: uploads, live connections and scheduled jobs are held by the running service.
  replicas: 1
  strategy: {{type: Recreate}}
  selector:
    matchLabels: {{app: {name}}}
  template:
    metadata:
      labels: {{app: {name}, app.kubernetes.io/part-of: brightforth}}
    spec:
      enableServiceLinks: false
      automountServiceAccountToken: false
      securityContext: {{runAsNonRoot: true, runAsUser: 65534, runAsGroup: 65534, fsGroup: 65534}}
      containers:
        - name: {name}
          image: brightforth/brightforth-{name}:local
          imagePullPolicy: IfNotPresent
          ports:
            - {{containerPort: {port}}}
          # Public addresses, and the database, come from this map. k8s.sh writes it.
          envFrom:
            - configMapRef: {{name: {name}-urls, optional: true}}
          env:
{e}          volumeMounts:
{mounts}          startupProbe:
            httpGet: {{path: /health, port: {port}}}
            periodSeconds: 5
            failureThreshold: 60
          readinessProbe:
            httpGet: {{path: /health, port: {port}}}
            periodSeconds: 10
          livenessProbe:
            httpGet: {{path: /health, port: {port}}}
            periodSeconds: 20
          securityContext:
            allowPrivilegeEscalation: false
            capabilities: {{drop: [ALL]}}
          resources:
            requests: {{cpu: 100m, memory: 384Mi}}
            limits: {{memory: {limit}}}
      volumes:
{vols}---
apiVersion: v1
kind: Service
metadata:
  name: {name}
spec:
  selector: {{app: {name}}}
  ports:
    - {{port: {port}, targetPort: {port}}}
''' + pvc)
open('base/kustomization.yaml','w').write('''apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
namespace: brightforth
resources:
''' + ''.join(f'  - {n}.yaml\n' for n,*_ in svcs) + '  - web.yaml\n')
