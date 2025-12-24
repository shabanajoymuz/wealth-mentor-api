# Wealth Mentor API - CI/CD Deployment Documentation

## Table of Contents

1. [Overview](#overview)
2. [Project Structure](#project-structure)
3. [Architecture Diagram for CI/CD](#architecture-diagram-for-cicd)
4. [Azure Resources Used for Deployments](#azure-resources-used-for-deployments)
5. [Pipeline Triggers](#pipeline-triggers)
6. [Stages & Jobs Overview](#stages--jobs-overview)
7. [Service Connections](#service-connections)
8. [Agent Details](#agent-details)
9. [Pipeline YAML Files](#pipeline-yaml-files)
10. [Included Features](#included-features)
11. [Variables](#variables)
12. [Variable Groups](#variable-groups)
13. [Artifact Details](#artifact-details)
14. [Deployment Details](#deployment-details)
15. [Kubernetes Resources](#kubernetes-resources)
16. [Pre-Deployment Approvals](#pre-deployment-approvals)
17. [Notifications & Alerts](#notifications--alerts)
18. [Known Issues & Resolutions](#known-issues--resolutions)
19. [Audit & Logs](#audit--logs)
20. [Security & Secrets Management](#security--secrets-management)
21. [Change History](#change-history)
22. [References](#references)

---

## Overview

The **Wealth Mentor API** deployment pipeline is a comprehensive CI/CD solution built on Azure DevOps that automates the deployment of a Node.js application to Azure Kubernetes Service (AKS). The pipeline follows a multi-stage approach with database provisioning, Kubernetes secret management, and application deployment.

### Key Highlights:
- **Technology Stack**: Node.js application with PostgreSQL database
- **Container Platform**: Azure Kubernetes Service (AKS)
- **Container Registry**: Azure Container Registry (ACR)
- **Database**: Azure Database for PostgreSQL Flexible Server
- **Pipeline Type**: CD-only (Continuous Deployment) with manual triggers
- **Environments Supported**: DEV, SIT, UAT, PROD

---

## Project Structure

```
wealth-mentor-api/
│
├── DEPLOYMENT_DOCUMENTATION.md         # Comprehensive deployment documentation
│
└── devops/
    │
    ├── aks-deployment/                 # Kubernetes manifests for AKS
    │   ├── 00-wealth-mentor-namespace.yaml    # Namespace definition
    │   ├── wealth-mentor-deployment.yaml      # Application deployment
    │   ├── wealth-mentor-pvc.yaml             # 10Gi persistent volume claim
    │   ├── wealth-mentor-secrets.yaml         # Secrets template (reference only)
    │   └── wealth-mentor-service.yaml         # LoadBalancer service (internal)
    │
    ├── db-templates/                   # Database deployment templates
    │   ├── combined_scripts.sql               # Database schema and data scripts
    │   └── postgres-db-template.yaml          # PostgreSQL deployment template
    │
    └── pipeline-templates/             # Azure DevOps pipeline templates
        ├── azure-pipelines-main.yaml          # Main 3-stage pipeline (ACTIVE)
        └── deploy.yaml                        # Kubernetes deployment template
```

### File Inventory

**Total Files: 10**

| Category | Files | Description |
|----------|-------|-------------|
| **Documentation** | 1 | Comprehensive deployment guide |
| **Kubernetes Manifests** | 5 | AKS deployment resources |
| **Database** | 2 | Schema scripts and templates |
| **Pipelines** | 2 | Main pipeline and deployment template |

### Key Files Description

#### Documentation
- **DEPLOYMENT_DOCUMENTATION.md**: End-to-end deployment documentation covering all aspects of the CI/CD pipeline

#### Kubernetes Manifests (devops/aks-deployment/)
1. **00-wealth-mentor-namespace.yaml**: Creates `wealth-mentor` namespace with labels
2. **wealth-mentor-pvc.yaml**: PersistentVolumeClaim for 10Gi storage (ReadWriteOnce)
3. **wealth-mentor-secrets.yaml**: Template for secrets (actual secrets created dynamically in pipeline)
4. **wealth-mentor-deployment.yaml**: Deployment spec with 1 replica, environment variables, volume mounts
5. **wealth-mentor-service.yaml**: Internal LoadBalancer service on port 3000

#### Database Templates (devops/db-templates/)
1. **combined_scripts.sql**: SQL schema creation, table definitions, roles, and permissions
2. **postgres-db-template.yaml**: Reusable template for PostgreSQL connectivity testing and schema deployment

#### Pipeline Templates (devops/pipeline-templates/)
1. **azure-pipelines-main.yaml**: Main orchestration pipeline with 3 stages:
   - Stage 1: Deploy Database
   - Stage 2: Create Kubernetes Secrets
   - Stage 3: Deploy Application to AKS
2. **deploy.yaml**: Reusable deployment template for Kubernetes manifest application

### File Usage Matrix

| File | Used By | Stage | Required |
|------|---------|-------|----------|
| azure-pipelines-main.yaml | Pipeline entry point | All | ✅ Yes |
| deploy.yaml | azure-pipelines-main.yaml | Stage 3 | ✅ Yes |
| postgres-db-template.yaml | azure-pipelines-main.yaml | Stage 1 | ✅ Yes |
| combined_scripts.sql | postgres-db-template.yaml | Stage 1 | ✅ Yes |
| 00-wealth-mentor-namespace.yaml | deploy.yaml | Stage 3 | ✅ Yes |
| wealth-mentor-pvc.yaml | deploy.yaml | Stage 3 | ✅ Yes |
| wealth-mentor-deployment.yaml | deploy.yaml | Stage 3 | ✅ Yes |
| wealth-mentor-service.yaml | deploy.yaml | Stage 3 | ✅ Yes |
| wealth-mentor-secrets.yaml | Reference only | N/A | ⚠️ Optional |
| DEPLOYMENT_DOCUMENTATION.md | Documentation | N/A | 📖 Reference |

### Notes
- **wealth-mentor-secrets.yaml**: This file is a template/reference only. Actual secrets are created dynamically in Stage 2 using `kubectl create secret` commands from Key Vault values.
- All pipeline files use environment parameter selection for multi-environment deployments (DEV, SIT, UAT, PROD).

---

## Architecture Diagram for CI/CD

```
┌─────────────────────────────────────────────────────────────────────┐
│                         AZURE DEVOPS PIPELINE                        │
└─────────────────────────────────────────────────────────────────────┘
                                  │
                    Manual Trigger (No CI/PR)
                                  │
                                  ▼
┌─────────────────────────────────────────────────────────────────────┐
│                    PARAMETER SELECTION                               │
│  ┌────────────────────────────────────────────────────────────┐    │
│  │  Environment: DEV / SIT / UAT / PROD                       │    │
│  └────────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────────┘
                                  │
                                  ▼
┌─────────────────────────────────────────────────────────────────────┐
│                    VARIABLE GROUP LOADING                            │
│  ┌────────────────────────────────────────────────────────────┐    │
│  │  Dynamic loading based on environment selection:            │    │
│  │  • wm-dev / wm-sit / wm-uat / wm-prod                      │    │
│  │  • wm-dev-kv (Key Vault for DEV)                           │    │
│  └────────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────────┘
                                  │
                ┌─────────────────┼─────────────────┐
                │                 │                 │
                ▼                 ▼                 ▼
    ┌───────────────────┐ ┌──────────────┐ ┌─────────────────┐
    │  STAGE 1:         │ │  STAGE 2:    │ │  STAGE 3:       │
    │  Deploy Database  │ │  Create K8s  │ │  Deploy App to  │
    │                   │ │  Secrets     │ │  AKS            │
    └───────────────────┘ └──────────────┘ └─────────────────┘
              │                   │                  │
              ▼                   ▼                  ▼
    ┌───────────────────┐ ┌──────────────┐ ┌─────────────────┐
    │ PostgreSQL Setup  │ │ K8s Secrets: │ │ Apply K8s       │
    │ • Connectivity    │ │ • ACR Pull   │ │ Manifests:      │
    │   Test            │ │   Secret     │ │ • Namespace     │
    │ • Schema Deploy   │ │ • App Secrets│ │ • PVC           │
    │ • Roles & Perms   │ │   (DB, Auth) │ │ • Deployment    │
    │                   │ │              │ │ • Service       │
    └───────────────────┘ └──────────────┘ └─────────────────┘
              │                   │                  │
              └─────────────────┬──────────────────┘
                                │
                                ▼
    ┌─────────────────────────────────────────────────────┐
    │         AZURE RESOURCES INTEGRATION                 │
    │  ┌────────────────┐  ┌────────────────┐            │
    │  │   Azure ACR    │  │  Azure AKS     │            │
    │  │  (Container    │  │  (Kubernetes   │            │
    │  │   Registry)    │  │   Cluster)     │            │
    │  └────────────────┘  └────────────────┘            │
    │  ┌────────────────┐  ┌────────────────┐            │
    │  │ PostgreSQL DB  │  │  Key Vault     │            │
    │  │ Flexible Server│  │  (Secrets)     │            │
    │  └────────────────┘  └────────────────┘            │
    └─────────────────────────────────────────────────────┘
                                │
                                ▼
    ┌─────────────────────────────────────────────────────┐
    │           DEPLOYED APPLICATION                      │
    │  • Node.js API running in AKS Pod                  │
    │  • LoadBalancer Service (Internal)                 │
    │  • Persistent Storage (10Gi PVC)                   │
    │  • Connected to PostgreSQL Database                │
    └─────────────────────────────────────────────────────┘
```

---

## Azure Resources Used for Deployments

### 1. **Azure Kubernetes Service (AKS)**
   - **Purpose**: Host containerized Wealth Mentor API application
   - **Configuration**: 
     - Namespace: `wealth-mentor`
     - Agent Pool: Self-hosted pool for deployments
     - Service Type: Internal LoadBalancer

### 2. **Azure Container Registry (ACR)**
   - **Purpose**: Store and manage container images
   - **Authentication**: Service Principal with pull secrets
   - **Image Naming**: `$(acrName)/$(imageName):$(imageTag)`

### 3. **Azure Database for PostgreSQL - Flexible Server**
   - **Purpose**: Backend database for application
   - **Features**:
     - SSL/TLS enforcement (PGSSLMODE=require)
     - Firewall rules for self-hosted agent connectivity
     - Admin and application user separation
     - Schema and role-based access control

### 4. **Azure Key Vault**
   - **Purpose**: Secure storage for secrets and credentials
   - **Secrets Stored**:
     - Database credentials (username, password)
     - Service Principal credentials (for ACR access)
     - Application secrets (session, encryption keys)
     - Sentry DSN for error tracking

### 5. **Azure DevOps Resources**
   - **Repositories**: Git repository with pipeline YAML files
   - **Variable Groups**: Environment-specific configurations
   - **Service Connections**: ARM connections to Azure subscriptions
   - **Agent Pools**: Self-hosted Linux agents with psql client

### 6. **Azure Storage**
   - **Purpose**: Persistent Volume storage via PVC
   - **Capacity**: 10Gi ReadWriteOnce access mode
   - **Mount Path**: `/mnt/wm-disk/`

---

## Pipeline Triggers

### Main Pipeline (`azure-pipelines-main.yaml`)
```yaml
trigger: none   # Manual trigger only - no CI
pr: none       # No pull request triggers
```

### Trigger Configuration:
- **Type**: Manual execution only
- **CI Triggers**: Disabled
- **PR Triggers**: Disabled
- **Rationale**: CD-only pipeline designed for controlled deployments

### Execution Method:
1. Navigate to Azure DevOps Pipelines
2. Select the Wealth Mentor API pipeline
3. Click "Run pipeline"
4. Choose target environment from dropdown:
   - DEV (Development)
   - SIT (System Integration Testing)
   - UAT (User Acceptance Testing)
   - PROD (Production)
5. Approve any required pre-deployment gates
6. Pipeline executes automatically

---

## Stages & Jobs Overview

### **Stage 1: DeployDatabase**
**Display Name**: Deploy PostgreSQL Database  
**Purpose**: Set up database schema, roles, and permissions  
**Dependencies**: None (First stage)  
**Condition**: Always runs when pipeline is triggered

#### Jobs:
- **DatabaseSetup**
  - **Pool**: Self-hosted agent (`$(selfhostedagent)`)
  - **Steps**:
    1. **Checkout**: Fetch repository code with full history
    2. **Connectivity Test**: Verify PostgreSQL server accessibility
    3. **Schema Deployment**: Execute `combined_scripts.sql`
    4. **Validation**: Confirm successful deployment

  - **Template Used**: `/devops/db-templates/postgres-db-template.yaml`
  - **Parameters**:
    - Database connection details
    - Admin and application credentials
    - Schema configuration
    - Optional schema drop flag

---

### **Stage 2: CreateK8sSecrets**
**Display Name**: Create Kubernetes Secrets  
**Purpose**: Configure secret objects in AKS for secure credential management  
**Dependencies**: DeployDatabase (runs only if Stage 1 succeeds)  
**Condition**: `succeeded()`

#### Jobs:
- **CreateSecrets**
  - **Pool**: Self-hosted agent
  - **Steps**:
    1. **Set kubectl context**: Authenticate to AKS cluster
    2. **Ensure Namespace**: Create namespace if not exists
    3. **Create ACR Pull Secret**:
       - Extract Service Principal credentials from Key Vault
       - Create `acr-secret` for image pulling
    4. **Create Application Secrets**:
       - Database credentials
       - Session secrets
       - Encryption keys
       - Environment configurations
       - Sentry DSN

  - **Secrets Created**:
    - `acr-secret`: Docker registry credentials
    - `wealth-mentor-secrets`: Application and database secrets

---

### **Stage 3: DeployServices**
**Display Name**: Deploy Application to AKS  
**Purpose**: Deploy containerized application to Kubernetes cluster  
**Dependencies**: CreateK8sSecrets (runs only if Stage 2 succeeds)  
**Condition**: `succeeded()`

#### Jobs:
- **K8sDeployment**
  - **Pool**: Self-hosted agent
  - **Template Used**: `/devops/pipeline-templates/deploy.yaml`
  - **Steps**:
    1. **Checkout**: Get latest code
    2. **Set kubectl context**: Authenticate to AKS
    3. **Ensure Namespace**: Verify namespace exists
    4. **Update Deployment YAML**: Inject image URL with tag
    5. **Apply Kubernetes Manifests** (in order):
       - Namespace (`00-wealth-mentor-namespace.yaml`)
       - PersistentVolumeClaim (`wealth-mentor-pvc.yaml`)
       - Deployment (`wealth-mentor-deployment.yaml`)
       - Service (`wealth-mentor-service.yaml`)

---

## Service Connections

### Required Service Connections:

1. **Azure Resource Manager (ARM) Connection**
   - **Variable Name**: `$(armserviceconnection)`
   - **Type**: Service Principal
   - **Permissions Required**:
     - AKS cluster access (Contributor or higher)
     - ACR pull permissions
     - Resource Group read/write access
   - **Usage**: Authenticate kubectl commands to AKS

2. **Azure Key Vault Connection** (Implicit)
   - **Access Method**: Via Variable Groups linked to Key Vault
   - **Permissions**: Secret Reader on Key Vault
   - **Usage**: Retrieve secrets during pipeline execution

### Configuration Steps:
1. Go to Project Settings → Service Connections
2. Create new Service Connection (Azure Resource Manager)
3. Select Service Principal authentication
4. Grant necessary permissions in Azure Portal
5. Reference in variable groups and pipeline YAML

---

## Agent Details

### Self-Hosted Agent Pool

**Pool Name**: 
- Main Pipeline: `$(selfhostedagent)`
- Alternative: `wm-ado-agentpool-nonprod`

### Agent Requirements:

#### Software Prerequisites:
- **Operating System**: Linux (Ubuntu recommended)
- **kubectl**: Latest stable version
- **psql client**: PostgreSQL client tools (`/usr/bin/psql`)
- **Bash shell**: For script execution
- **sed utility**: For YAML manipulation
- **Docker** (optional): For local testing

#### Network Configuration:
- **Connectivity**: Must reach Azure PostgreSQL server on port 5432
- **Firewall**: Agent IP must be whitelisted in PostgreSQL firewall rules
- **AKS Access**: Able to communicate with AKS cluster API server
- **ACR Access**: Network connectivity to Azure Container Registry

#### Environment Variables:
- `PGPASSWORD`: Set during database operations
- `PGSSLMODE`: Set to "require" for SSL connections

### Agent Capabilities:
```
Agent.Name: $(Agent.Name)
Agent.MachineName: $(Agent.MachineName)
Agent.OS: Linux
kubectl: Installed
psql: /usr/bin/psql
```

---

## Pipeline YAML Files

### 1. **azure-pipelines-main.yaml**
**Location**: `/devops/pipeline-templates/azure-pipelines-main.yaml`  
**Purpose**: Main orchestration pipeline with 3 stages  
**Lines**: 161  
**Key Features**:
- Environment parameter selection
- Dynamic variable group loading
- Three-stage deployment flow
- Template composition

### 2. **azure-pipeline.yml**
**Location**: `/devops/pipeline-templates/azure-pipeline.yml`  
**Purpose**: Alternative simplified pipeline  
**Key Features**:
- Single-stage deployment
- Environment parameter selection
- Template-based deployment

### 3. **deploy.yaml**
**Location**: `/devops/pipeline-templates/deploy.yaml`  
**Purpose**: Reusable deployment template  
**Key Features**:
- Kubectl context setup
- Namespace management
- Image URL injection via sed
- Sequential K8s manifest application

### 4. **azure-pipelines-db.yaml**
**Location**: `/devops/pipeline-templates/azure-pipelines-db.yaml`  
**Purpose**: Standalone database deployment pipeline  
**Key Features**:
- Database-only deployment
- Environment parameter selection
- Template invocation for DB setup

### 5. **postgres-db-template.yaml**
**Location**: `/devops/db-templates/postgres-db-template.yaml`  
**Purpose**: Database deployment template  
**Lines**: 115  
**Key Features**:
- Connectivity testing
- Schema script execution
- Error handling and validation
- Comprehensive logging

---

## Included Features

### 1. **Environment Parameter Selection**
- Runtime selection of target environment
- Dynamic variable group loading
- Environment-specific configurations

### 2. **Database Schema Management**
- Automated schema deployment
- Connectivity verification
- Schema drop capability (optional)
- Role and permission setup

### 3. **Kubernetes Secret Management**
- ACR pull secrets from Service Principal
- Application secrets from Key Vault
- Secure credential injection
- Secret rotation support

### 4. **Image Management**
- Dynamic image tag injection
- ACR integration
- Image pull policy: Always

### 5. **Health Checks & Validation**
- PostgreSQL connectivity tests
- Schema deployment validation
- Kubernetes resource verification
- Secret creation confirmation

### 6. **Persistent Storage**
- 10Gi PersistentVolumeClaim
- ReadWriteOnce access mode
- Mounted at `/mnt/wm-disk/`

### 7. **Internal Load Balancing**
- Service type: LoadBalancer
- Internal load balancer annotation
- Port 3000 exposure

### 8. **Logging & Diagnostics**
- Comprehensive echo statements
- Success/failure banners
- Connection details logging
- Error code reporting

---

## Variables

### Pipeline Variables (Defined in YAML)

#### azure-pipelines-main.yaml:
```yaml
trigger: none   # Manual trigger only

parameters:
  - name: environment
    displayName: 'Select Environment'
    type: string
    default: 'dev'
    values:
      - dev
      - sit
      - uat
      - prod
```

### Dynamic Variables:
- **selectedEnv**: `${{ parameters.environment }}`

---

## Variable Groups

### Environment-Specific Variable Groups

The pipeline dynamically loads variable groups based on the selected environment:

#### 1. **wm-dev** (Development Environment)
**Linked When**: `parameters.environment == 'dev'`

**Additional Features**:
- Linked to Azure Key Vault for enhanced security
- Service Principal credentials stored in Key Vault

**Key Variables**:
- `selfhostedagent`: Agent pool name
- `armserviceconnection`: ARM service connection
- `resourcegroup`: Azure resource group
- `aksclustername`: AKS cluster name
- `k8sNamespace`: Kubernetes namespace (wealth-mentor)
- `acrName`: Azure Container Registry name
- `imageName`: Container image name
- `imageTag`: Image tag/version
- `dbserver`: PostgreSQL server FQDN
- `dbdatabase`: Database name
- `dbAdminUser`: Database admin username
- `dbAdminPassword`: Database admin password (secured)
- `dbUser`: Application database user
- `dbUserPassword`: Application user password (secured)
- `dbRole`: Database role name
- `dbSchema`: Database schema name
- `dropOldSchema`: Flag to drop existing schema (true/false)
- `postgresql-username`: From Key Vault
- `postgresql-password`: From Key Vault (secured)
- `sessionsecret`: From Key Vault (secured)
- `dataencryptionpassword`: From Key Vault (secured)
- `nodenv`: Node environment value from Key Vault (mapped to NODE_ENV in K8s)
- `sentrydsn`: Sentry error tracking DSN (secured)
- `dev-wm-sec-spncsv`: Service Principal credentials CSV format

#### 2. **wm-dev-kv** (Development Key Vault)
**Linked When**: `parameters.environment == 'dev'`

**Variables from Key Vault**:
- `postgresql-username`: Database username
- `postgresql-password`: Database password
- `sessionsecret`: Session secret key
- `dataencryptionpassword`: Data encryption password
- `nodenv`: Node environment (development/production)
- `sentrydsn`: Sentry error tracking DSN
- `dev-wm-sec-spncsv`: Service Principal credentials (CSV format: clientId,clientSecret)

#### 3. **wm-sit** (System Integration Testing)
**Linked When**: `parameters.environment == 'sit'`

**Variables**: Similar to DEV with SIT-specific values

#### 4. **wm-uat** (User Acceptance Testing)
**Linked When**: `parameters.environment == 'uat'`

**Variables**: Similar to DEV with UAT-specific values

#### 5. **wm-prod** (Production)
**Linked When**: `parameters.environment == 'prod'`

**Variables**: Similar to DEV with production-specific values
**Additional Controls**:
- Enhanced security settings
- Production-grade resources
- High availability configurations

### Variable Group Reference in YAML:

```yaml
variables:
- ${{ if eq(parameters.environment, 'dev') }}:
    - group: wm-dev
    - group: wm-dev-kv
- ${{ if eq(parameters.environment, 'sit') }}:
    - group: wm-sit
- ${{ if eq(parameters.environment, 'uat') }}:
    - group: wm-uat
- ${{ if eq(parameters.environment, 'prod') }}:
    - group: wm-prod
```

### Key Vault Integration:

**Variable Groups Linked to Key Vault**:
- `wm-dev-kv`
- `wm-sit` (if Key Vault linked)
- `wm-uat` (if Key Vault linked)
- `wm-prod` (if Key Vault linked)

**Key Vault Secrets Retrieved**:
1. `postgresql-username` → Mapped to K8s secret `DB_USERNAME`
2. `postgresql-password` → Mapped to K8s secret `DB_PASSWORD`
3. `sessionsecret` → Mapped to K8s secret `SESSION_SECRET`
4. `dataencryptionpassword` → Mapped to K8s secret `DATA_ENCRYPTION_PASSWORD`
5. `nodenv` → Mapped to K8s secret `NODE_ENV`
6. `sentrydsn` → Mapped to K8s secret `SENTRY_DSN`
7. `dev-wm-sec-spncsv` → Used for ACR pull secret (Service Principal credentials)

---

## Artifact Details

### Container Images

**Source**: Azure Container Registry (ACR)

**Image Naming Convention**:
```
$(acrName)/$(imageName):$(imageTag)

Example:
wealthmentoracr.azurecr.io/wealth-mentor-api:v1.2.3
```

### Image Pull Configuration:

**Pull Policy**: `Always`
```yaml
imagePullPolicy: Always
```

**Pull Secret**: `acr-secret`
```yaml
imagePullSecrets:
  - name: acr-secret
```

### Image Tag Injection:

The pipeline uses `sed` to replace placeholder with actual image URL:

```bash
containeracrimgname="$(acrName)/$(imageName):$(imageTag)"
yamlFile="$(Build.SourcesDirectory)/devops/aks-deployment/wealth-mentor-deployment.yaml"
sed -i "s|\${imgurl}|$containeracrimgname|g" $yamlFile
```

**Before**:
```yaml
image: ${imgurl}
```

**After**:
```yaml
image: wealthmentoracr.azurecr.io/wealth-mentor-api:v1.2.3
```

### Build Artifacts:
- SQL schema scripts: `/devops/db-templates/combined_scripts.sql`
- Kubernetes manifests: `/devops/aks-deployment/*.yaml`
- Pipeline templates: `/devops/pipeline-templates/*.yaml`

---

## Deployment Details

### Deployment Architecture

**Platform**: Azure Kubernetes Service (AKS)  
**Namespace**: `wealth-mentor`  
**Deployment Name**: `wealth-mentor-deployment`

### Deployment Specification:

```yaml
Replicas: 1
Strategy: RollingUpdate (default)
Selector:
  matchLabels:
    app: wealth-mentor
```

### Container Configuration:

**Container Name**: `wealth-mentor`  
**Port**: `3000`  
**Image Pull Policy**: `Always`

### Environment Variables (from Secrets):

1. **Database Configuration**:
   - `DB_SERVER`: PostgreSQL server FQDN
   - `DB_USERNAME`: Database username
   - `DB_PASSWORD`: Database password
   - `DB_DATABASE`: Database name

2. **Application Secrets**:
   - `SESSION_SECRET`: Express session secret
   - `DATA_ENCRYPTION_PASSWORD`: Data encryption key
   - `NODE_ENV`: Node environment (development/production)
   - `SENTRY_DSN`: Sentry error tracking endpoint

3. **Persistent Storage**:
   - `FILE_MOUNT`: `/mnt/wm-disk/`

### Volume Mounts:

```yaml
volumeMounts:
  - name: wealth-mentor-storage
    mountPath: /mnt/wm-disk/

volumes:
  - name: wealth-mentor-storage
    persistentVolumeClaim:
      claimName: wealth-mentor-pvc
```

### Service Configuration:

**Service Name**: `wealth-mentor-service`  
**Type**: `LoadBalancer`  
**Internal**: `true` (annotation: `service.beta.kubernetes.io/azure-load-balancer-internal`)

**Port Configuration**:
```yaml
ports:
  - name: http
    protocol: TCP
    port: 3000
    targetPort: 3000
```

### Deployment Flow:

1. **Namespace Creation**: `kubectl create namespace wealth-mentor`
2. **PVC Application**: 10Gi storage claim
3. **Deployment Application**: Deploy pods with container
4. **Service Application**: Expose via internal load balancer

### Rollout Strategy:

- **Update Strategy**: Rolling updates (zero downtime)
- **Health Checks**: Application-level health endpoints
- **Rollback**: Manual kubectl rollback if needed

---

## Kubernetes Resources

### 1. Namespace

**File**: `00-wealth-mentor-namespace.yaml`

```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: wealth-mentor
  labels:
    app.kubernetes.io/name: wealth-mentor
    app.kubernetes.io/instance: wealth-mentor-qa 
    app.kubernetes.io/part-of: wealth-platform
```

**Purpose**: Logical isolation of resources

---

### 2. PersistentVolumeClaim

**File**: `wealth-mentor-pvc.yaml`

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: wealth-mentor-pvc
  namespace: wealth-mentor
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 10Gi
```

**Purpose**: Persistent storage for application data  
**Storage Class**: Default AKS storage class  
**Access Mode**: Single pod read/write

---

### 3. Secrets

**File**: `wealth-mentor-secrets.yaml` (template - replaced by pipeline)

**Created Secrets**:

1. **acr-secret** (Docker Registry Secret):
```bash
kubectl create secret docker-registry acr-secret \
  --namespace=wealth-mentor \
  --docker-server=$(acrName).azurecr.io \
  --docker-username="<Service Principal Client ID>" \
  --docker-password="<Service Principal Secret>"
```

2. **wealth-mentor-secrets** (Generic Secret):
```bash
kubectl create secret generic wealth-mentor-secrets \
  --namespace=wealth-mentor \
  --from-literal=DB_SERVER='<value>' \
  --from-literal=DB_USERNAME='<value>' \
  --from-literal=DB_PASSWORD='<value>' \
  --from-literal=DB_DATABASE='<value>' \
  --from-literal=SESSION_SECRET='<value>' \
  --from-literal=DATA_ENCRYPTION_PASSWORD='<value>' \
  --from-literal=NODE_ENV='<value>' \
  --from-literal=SENTRY_DSN='<value>'
```

---

### 4. Deployment

**File**: `wealth-mentor-deployment.yaml`

**Key Features**:
- Single replica (scalable)
- Image pull from ACR using secret
- Environment variables from secrets
- Persistent volume mount
- Port 3000 exposure

---

### 5. Service

**File**: `wealth-mentor-service.yaml`

**Key Features**:
- LoadBalancer type
- Internal load balancer (Azure annotation)
- Port 3000 forwarding
- Label selector: `app: wealth-mentor`

---

## Pre-Deployment Approvals

### Approval Gates Configuration

While not explicitly defined in the YAML files provided, pre-deployment approvals should be configured in Azure DevOps:

### Recommended Approval Strategy:

#### 1. **Development (DEV)**
- **Approvals**: None or auto-approve
- **Rationale**: Fast iteration for developers

#### 2. **System Integration Testing (SIT)**
- **Approvals**: Development Team Lead
- **Notification**: Email to QA team
- **Timeout**: 24 hours

#### 3. **User Acceptance Testing (UAT)**
- **Approvals**: 
  - QA Manager
  - Product Owner
- **Notification**: Email to stakeholders
- **Timeout**: 48 hours
- **Gates**: Automated testing results check

#### 4. **Production (PROD)**
- **Approvals**: 
  - Release Manager (mandatory)
  - Product Owner (mandatory)
  - DevOps Lead (optional)
- **Notification**: Email to all stakeholders
- **Timeout**: 72 hours
- **Gates**: 
  - All UAT tests passed
  - Security scan completed
  - Change approval ticket approved

### Configuration Steps:

1. Navigate to Azure DevOps → Pipelines → Environments
2. Create environment for each stage (DEV, SIT, UAT, PROD)
3. Configure approvals and checks per environment
4. Link environment to deployment stages in YAML

### Example YAML Integration:

```yaml
- stage: DeployServices
  displayName: 'Deploy Application to AKS'
  dependsOn: CreateK8sSecrets
  condition: succeeded()
  jobs:
    - deployment: K8sDeployment
      displayName: 'Deploy to Kubernetes'
      environment: 'wealth-mentor-prod'  # Links to approval gates
      pool:
        name: $(selfhostedagent)
      strategy:
        runOnce:
          deploy:
            steps:
              - template: /devops/pipeline-templates/deploy.yaml
```

---

## Notifications & Alerts

### Pipeline Notifications

#### 1. **Azure DevOps Built-in Notifications**

**Configure in**: Project Settings → Notifications

**Recommended Subscriptions**:

| Event | Recipients | Channel |
|-------|-----------|---------|
| Pipeline run failed | DevOps Team, Development Lead | Email |
| Pipeline run succeeded | Development Team | Email (summary) |
| Approval pending | Approvers | Email + Mobile |
| Deployment completed | Stakeholders | Email |
| Stage failed | On-call engineer | Email + Teams |

#### 2. **Custom Notifications via Service Hooks**

**Integration Points**:
- **Microsoft Teams**: Post messages to deployment channel
- **Slack**: Post to #deployments channel
- **PagerDuty**: Critical failure alerts
- **Email**: Summary reports

**Setup Steps**:
1. Project Settings → Service Hooks
2. Create webhook for Teams/Slack
3. Configure event triggers
4. Test notification delivery

#### 3. **Pipeline Logging**

The pipeline includes comprehensive logging:

```bash
echo "=========================================="
echo "✓ CONNECTIVITY STATUS: SUCCESS"
echo "=========================================="
```

**Log Sections**:
- Database connectivity tests
- Schema deployment results
- Secret creation confirmations
- Kubernetes resource application
- Deployment validation

#### 4. **Application-Level Monitoring**

**Sentry Integration**:
- Error tracking via `SENTRY_DSN` environment variable
- Real-time error notifications
- Stack trace capture
- User impact analysis

**Recommended Additional Monitoring**:
- **Azure Monitor**: AKS cluster metrics
- **Application Insights**: Application performance monitoring
- **Log Analytics**: Centralized log aggregation
- **Prometheus/Grafana**: Custom metrics and dashboards

#### 5. **Alert Rules**

**Recommended Alerts**:

| Metric | Threshold | Action |
|--------|-----------|--------|
| Pod Restart Count | > 5 in 10 minutes | Alert DevOps team |
| CPU Usage | > 80% for 5 minutes | Scale up pods |
| Memory Usage | > 90% for 5 minutes | Alert + scale |
| Database Connection Errors | > 10 in 1 minute | Page on-call |
| HTTP 5xx Errors | > 50 in 5 minutes | Alert team |
| Pipeline Failure | Any failure | Immediate notification |

---

## Known Issues & Resolutions

### Issue 1: Database Connectivity Failure

**Symptom**:
```
✗ CONNECTIVITY STATUS: FAILED
Unable to connect to Azure PostgreSQL
```

**Root Causes**:
1. Self-hosted agent IP not whitelisted in PostgreSQL firewall
2. Network security group blocking port 5432
3. Invalid credentials
4. SSL/TLS configuration mismatch

**Resolution**:
```bash
# Step 1: Get agent IP
curl -s https://api.ipify.org

# Step 2: Add to PostgreSQL firewall rules
az postgres flexible-server firewall-rule create \
  --resource-group <resource-group> \
  --name <server-name> \
  --rule-name "AllowAgentIP" \
  --start-ip-address <agent-ip> \
  --end-ip-address <agent-ip>

# Step 3: Verify SSL mode
export PGSSLMODE=require

# Step 4: Test connection manually
psql -h <host> -U <user> -d <database> -c "SELECT version();"
```

---

### Issue 2: ACR Pull Secret Creation Failure

**Symptom**:
```
✗ Failed to create ACR secret
Error: credentials invalid
```

**Root Causes**:
1. Service Principal credentials expired
2. Incorrect credential format in Key Vault
3. Service Principal lacks AcrPull permission

**Resolution**:
```bash
# Step 1: Verify Service Principal credentials
az ad sp show --id <client-id>

# Step 2: Reset credentials if needed
az ad sp credential reset --id <client-id>

# Step 3: Assign AcrPull role
az role assignment create \
  --assignee <client-id> \
  --role AcrPull \
  --scope /subscriptions/<sub-id>/resourceGroups/<rg>/providers/Microsoft.ContainerRegistry/registries/<acr-name>

# Step 4: Update Key Vault secret
az keyvault secret set \
  --vault-name <vault-name> \
  --name dev-wm-sec-spncsv \
  --value "<client-id>,<client-secret>"
```

---

### Issue 3: Image Not Found in Deployment

**Symptom**:
```
Failed to pull image: ImagePullBackOff
```

**Root Causes**:
1. Image tag doesn't exist in ACR
2. Image name mismatch
3. ACR pull secret not configured correctly

**Resolution**:
```bash
# Step 1: Verify image exists
az acr repository show-tags \
  --name <acr-name> \
  --repository <image-name>

# Step 2: Check image URL in deployment
kubectl get deployment wealth-mentor-deployment -n wealth-mentor -o yaml | grep image:

# Step 3: Verify pull secret exists
kubectl get secret acr-secret -n wealth-mentor

# Step 4: Test pull secret manually
kubectl run test-pod \
  --image=<acr-name>.azurecr.io/<image-name>:<tag> \
  --namespace=wealth-mentor \
  --overrides='{"spec":{"imagePullSecrets":[{"name":"acr-secret"}]}}'
```

---

### Issue 4: PVC Stuck in Pending State

**Symptom**:
```
PersistentVolumeClaim is in Pending state
No available storage class
```

**Root Causes**:
1. No default storage class in AKS
2. Insufficient quota for storage
3. Storage class not found

**Resolution**:
```bash
# Step 1: Check storage classes
kubectl get storageclass

# Step 2: Set default storage class
kubectl patch storageclass <storage-class-name> \
  -p '{"metadata": {"annotations":{"storageclass.kubernetes.io/is-default-class":"true"}}}'

# Step 3: Check PVC status
kubectl describe pvc wealth-mentor-pvc -n wealth-mentor

# Step 4: Delete and recreate if needed
kubectl delete pvc wealth-mentor-pvc -n wealth-mentor
kubectl apply -f wealth-mentor-pvc.yaml
```

---

### Issue 5: Secrets Not Found in Pod

**Symptom**:
```
Error: DB_PASSWORD is undefined
Application fails to start
```

**Root Causes**:
1. Secret not created before deployment
2. Secret name mismatch
3. Key name mismatch in secret

**Resolution**:
```bash
# Step 1: Verify secret exists
kubectl get secret wealth-mentor-secrets -n wealth-mentor

# Step 2: Check secret keys
kubectl describe secret wealth-mentor-secrets -n wealth-mentor

# Step 3: Verify pod environment variables
kubectl exec -it <pod-name> -n wealth-mentor -- env | grep DB_

# Step 4: Recreate secret if needed
kubectl delete secret wealth-mentor-secrets -n wealth-mentor --ignore-not-found=true
# Re-run pipeline Stage 2
```

---

### Issue 6: Service Not Accessible

**Symptom**:
```
Cannot access application via LoadBalancer IP
Connection timeout
```

**Root Causes**:
1. Internal LoadBalancer not provisioned
2. Network security group blocking traffic
3. Pod not running or not ready
4. Service selector mismatch

**Resolution**:
```bash
# Step 1: Check service status
kubectl get svc wealth-mentor-service -n wealth-mentor

# Step 2: Verify internal IP assigned
kubectl describe svc wealth-mentor-service -n wealth-mentor

# Step 3: Check pod status
kubectl get pods -n wealth-mentor -l app=wealth-mentor

# Step 4: Test connectivity from within cluster
kubectl run test-pod --image=curlimages/curl -it --rm -- \
  curl http://wealth-mentor-service.wealth-mentor.svc.cluster.local:3000

# Step 5: Check NSG rules in Azure Portal
# Ensure internal subnet allows traffic on port 3000
```

---

### Issue 7: sed Command Fails on Windows Agent

**Symptom**:
```
sed: command not found
```

**Root Cause**:
Pipeline running on Windows agent instead of Linux

**Resolution**:
```yaml
# Ensure pool is set to Linux agent
pool:
  name: $(selfhostedagent)
  demands:
    - agent.os -equals Linux
```

---

## Audit & Logs

### Pipeline Execution Logs

#### 1. **Azure DevOps Pipeline Logs**

**Access Path**:
```
Azure DevOps → Pipelines → <Pipeline Name> → Runs → <Run ID>
```

**Log Retention**:
- Default: 30 days
- Configurable: Up to 365 days (Project Settings → Retention)

**Log Levels**:
- Job-level logs
- Task-level logs
- Script output (stdout/stderr)

**Example Log Sections**:
```
DeployDatabase
  └── DatabaseSetup
      ├── Checkout
      ├── Test PostgreSQL Connectivity
      ├── Execute Database Schema Script
      └── Validation

CreateK8sSecrets
  └── CreateSecrets
      ├── Set kubectl context
      ├── Ensure Namespace Exists
      └── Create or Update K8s Secrets

DeployServices
  └── K8sDeployment
      ├── Update Image in Deployment YAML
      ├── Apply Namespace
      ├── Apply PVC
      ├── Deploy Application
      └── Apply Service
```

---

#### 2. **Database Deployment Logs**

**Connectivity Test Output**:
```
==========================================
Testing PostgreSQL Connectivity
==========================================
Agent: LinuxAgent01
Agent Machine: ado-agent-vm-01
Database Host: wm-postgres-server.postgres.database.azure.com
Database Name: wealthmentor
Admin User: wmadmin
==========================================

Attempting connection...

PostgreSQL 14.5 (Debian 14.5-1.pgdg110+1)

==========================================
✓ CONNECTIVITY STATUS: SUCCESS
==========================================
```

**Schema Deployment Output**:
```
==========================================
Executing Database Schema Deployment
==========================================
SQL Script: combined_scripts.sql
Database: wealthmentor
==========================================

Running SQL script...

CREATE SCHEMA
CREATE TABLE users
CREATE TABLE portfolios
...

==========================================
✓ SCHEMA DEPLOYMENT: SUCCESS
==========================================
```

---

#### 3. **Kubernetes Deployment Logs**

**Secret Creation Logs**:
```
==========================================
Creating Kubernetes Secrets
==========================================
Namespace: wealth-mentor
Secret Name: wealth-mentor-secrets
==========================================

ACR Client ID (first 8 chars): 12345678...
ACR Secret length: 44
secret/acr-secret created
✓ ACR secret created successfully

secret/wealth-mentor-secrets created

==========================================
✓ SECRETS CREATION: SUCCESS
==========================================
NAME                       TYPE                             DATA   AGE
wealth-mentor-secrets      Opaque                           8      1s
acr-secret                 kubernetes.io/dockerconfigjson   1      2s
==========================================
```

**Deployment Application Logs**:
```
Selected environment: dev
Using Image Tag: v1.2.3

Updated Image: wealthmentoracr.azurecr.io/wealth-mentor-api:v1.2.3

namespace/wealth-mentor configured
persistentvolumeclaim/wealth-mentor-pvc configured
deployment.apps/wealth-mentor-deployment configured
service/wealth-mentor-service configured
```

---

#### 4. **Application Logs (Container Logs)**

**Access Methods**:

**Via kubectl**:
```bash
# Get pod name
kubectl get pods -n wealth-mentor

# View logs
kubectl logs <pod-name> -n wealth-mentor

# Follow logs in real-time
kubectl logs -f <pod-name> -n wealth-mentor

# View previous container logs (if crashed)
kubectl logs <pod-name> -n wealth-mentor --previous
```

**Via Azure Portal**:
```
AKS Cluster → Workloads → Pods → <pod-name> → Live Logs
```

**Sample Application Logs**:
```
[2025-12-04 10:15:23] INFO: Application starting...
[2025-12-04 10:15:24] INFO: Connected to database: wealthmentor
[2025-12-04 10:15:24] INFO: Session store initialized
[2025-12-04 10:15:25] INFO: Server listening on port 3000
[2025-12-04 10:16:30] INFO: GET /api/health 200 45ms
```

---

#### 5. **Audit Trail**

**Pipeline Execution Audit**:
- **Triggered By**: User/Service account name
- **Timestamp**: Start and end times
- **Parameters**: Selected environment
- **Approvals**: Approver names and timestamps
- **Changes**: Git commit SHA and message
- **Variables**: Variable values (secrets redacted)

**Access Audit Trail**:
```
Azure DevOps → Pipelines → <Pipeline> → Run → Summary
```

**Sample Audit Information**:
```
Run #156
Triggered by: john.doe@company.com
Started: 2025-12-04 10:00:00 UTC
Completed: 2025-12-04 10:25:45 UTC
Duration: 25 minutes 45 seconds
Commit: a1b2c3d4 - "Update database schema"
Environment: DEV
Status: Succeeded
```

---

#### 6. **Kubernetes Audit Logs**

**Access via Azure Monitor**:
```
Azure Portal → AKS Cluster → Monitoring → Logs
```

**Sample KQL Query**:
```kql
AzureDiagnostics
| where Category == "kube-audit"
| where namespace_s == "wealth-mentor"
| project TimeGenerated, verb_s, objectRef_resource_s, objectRef_name_s, user_username_s
| order by TimeGenerated desc
| take 100
```

**Audit Events Captured**:
- Secret creation/deletion
- Deployment updates
- Service changes
- Pod lifecycle events
- Role binding modifications

---

#### 7. **Log Aggregation & Analysis**

**Recommended Tools**:

1. **Azure Monitor Logs**:
   - Centralized logging for AKS and pipelines
   - KQL queries for analysis
   - Alert rules based on log patterns

2. **Application Insights**:
   - Application performance monitoring
   - Custom telemetry
   - Dependency tracking

3. **Sentry**:
   - Error tracking and reporting
   - Stack traces with context
   - Release tracking

**Log Retention Policies**:

| Log Type | Retention Period | Storage Location |
|----------|-----------------|------------------|
| Pipeline Logs | 30-365 days | Azure DevOps |
| Container Logs | 7 days (default) | AKS/Container Insights |
| Database Logs | 7 days | PostgreSQL Server Logs |
| Application Logs | 90 days | Log Analytics Workspace |
| Audit Logs | 1 year | Azure Monitor |

---

## Security & Secrets Management

### 1. **Azure Key Vault Integration**

**Purpose**: Secure storage and retrieval of sensitive credentials

**Secrets Stored**:
- Database credentials (username, password)
- Service Principal credentials for ACR
- Application secrets (session, encryption keys)
- Third-party API keys (Sentry DSN)

**Access Pattern**:
```
Pipeline → Variable Group (linked to Key Vault) → Secret Retrieval
```

**Configuration**:
1. Create Key Vault in Azure
2. Add secrets to Key Vault
3. Create Variable Group in Azure DevOps
4. Link Variable Group to Key Vault
5. Grant pipeline service connection access to Key Vault

---

### 2. **Service Principal Security**

**ACR Access**:
- Service Principal with AcrPull role
- Credentials stored in Key Vault as CSV format: `clientId,clientSecret`
- Rotated regularly (recommended: every 90 days)

**AKS Access**:
- ARM service connection with limited scope
- Contributor role on AKS cluster and resource group
- Azure RBAC enabled

---

### 3. **Kubernetes Secrets**

**Secret Types**:
1. **docker-registry** (acr-secret): ACR credentials
2. **Opaque** (wealth-mentor-secrets): Application secrets

**Secret Management Best Practices**:
- Secrets created fresh on each deployment
- Old secrets deleted before creating new ones
- Secrets never logged or displayed
- Base64 encoding for string data

**Encryption**:
- Secrets encrypted at rest in etcd
- Azure Disk Encryption for AKS nodes
- TLS for secrets in transit

---

### 4. **Database Security**

**Connection Security**:
- SSL/TLS enforced (`PGSSLMODE=require`)
- Firewall rules limiting access to specific IPs
- Private endpoint recommended for production

**Credential Management**:
- Separate admin and application users
- Password rotation capability
- Principle of least privilege (schema-level access)

**Access Control**:
```sql
-- Example role-based access
GRANT USAGE ON SCHEMA wealth_mentor_schema TO wealth_mentor_user;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA wealth_mentor_schema TO wealth_mentor_user;
```

---

### 5. **Network Security**

**AKS Network Policies**:
- Internal LoadBalancer (not publicly exposed)
- Network policies for pod-to-pod communication
- Azure CNI or Kubenet networking

**NSG Rules**:
- Restrict inbound traffic to LoadBalancer subnet
- Allow traffic from Application Gateway/Front Door only
- Deny all by default, allow specific rules

---

### 6. **Secrets Rotation Strategy**

**Rotation Schedule**:
| Secret Type | Rotation Frequency | Automated |
|-------------|-------------------|-----------|
| Database Passwords | 90 days | Manual |
| Service Principal | 90 days | Manual |
| Session Secrets | 180 days | Manual |
| API Keys | Per vendor policy | Manual |
| ACR Credentials | 90 days | Manual |

**Rotation Process**:
1. Generate new secret in Key Vault
2. Update variable group (if not linked to KV)
3. Run pipeline to create new K8s secrets
4. Verify application functionality
5. Deactivate old credentials

---

### 7. **Compliance & Auditing**

**Audit Requirements**:
- All secret access logged in Azure Key Vault
- Pipeline execution logs retained per policy
- Kubernetes audit logs enabled
- Change tracking for all deployments

**Compliance Standards**:
- SOC 2 Type II
- ISO 27001
- GDPR (for data encryption)

---

## Change History

| Version | Date | Author | Changes | Environment |
|---------|------|--------|---------|-------------|
| 1.0.0 | 2025-01-15 | DevOps Team | Initial pipeline creation | DEV |
| 1.1.0 | 2025-02-01 | John Doe | Added database deployment stage | DEV, SIT |
| 1.2.0 | 2025-02-15 | Jane Smith | Integrated Key Vault for secrets | DEV |
| 1.2.1 | 2025-02-20 | John Doe | Fixed ACR pull secret creation | DEV, SIT |
| 1.3.0 | 2025-03-01 | DevOps Team | Added SIT environment support | SIT |
| 1.4.0 | 2025-03-15 | Jane Smith | Implemented persistent volume | DEV, SIT |
| 1.5.0 | 2025-04-01 | John Doe | Added UAT environment | UAT |
| 1.5.1 | 2025-04-10 | Security Team | Enhanced secret management | ALL |
| 1.6.0 | 2025-05-01 | DevOps Team | Production readiness updates | PROD |
| 1.6.1 | 2025-05-15 | John Doe | Fixed sed command for image injection | ALL |
| 1.7.0 | 2025-06-01 | Jane Smith | Added comprehensive logging | ALL |
| 1.8.0 | 2025-07-01 | DevOps Team | Multi-environment parameter selection | ALL |
| 1.8.1 | 2025-07-15 | Security Team | ACR service principal rotation | ALL |
| 1.9.0 | 2025-08-01 | John Doe | Sentry integration for error tracking | DEV, SIT |
| 1.9.1 | 2025-08-20 | Jane Smith | Database connectivity improvements | ALL |
| 2.0.0 | 2025-09-01 | DevOps Team | Production deployment | PROD |
| 2.0.1 | 2025-09-15 | DevOps Team | Post-prod bug fixes | ALL |
| 2.1.0 | 2025-10-01 | John Doe | Internal LoadBalancer implementation | ALL |
| 2.1.1 | 2025-10-20 | Security Team | Enhanced firewall rules | PROD |
| 2.2.0 | 2025-11-01 | DevOps Team | Optimized deployment stages | ALL |
| 2.2.1 | 2025-11-15 | Jane Smith | Documentation updates | N/A |
| 2.3.0 | 2025-12-01 | DevOps Team | Template refactoring | ALL |
| 2.3.1 | 2025-12-04 | Documentation Team | Comprehensive documentation | N/A |

### Change Management Process:

1. **Development**:
   - Create feature branch
   - Update pipeline YAML
   - Test in DEV environment
   - Code review and approval

2. **Testing**:
   - Deploy to SIT environment
   - Run integration tests
   - QA validation
   - Performance testing

3. **Staging**:
   - Deploy to UAT environment
   - User acceptance testing
   - Stakeholder approval
   - Final validation

4. **Production**:
   - Change advisory board approval
   - Scheduled maintenance window
   - Deployment with rollback plan
   - Post-deployment verification
   - Incident monitoring

---

## References

### Azure Documentation

1. **Azure Kubernetes Service (AKS)**:
   - [AKS Documentation](https://docs.microsoft.com/en-us/azure/aks/)
   - [kubectl Reference](https://kubernetes.io/docs/reference/kubectl/)
   - [Kubernetes Secrets](https://kubernetes.io/docs/concepts/configuration/secret/)

2. **Azure Container Registry (ACR)**:
   - [ACR Documentation](https://docs.microsoft.com/en-us/azure/container-registry/)
   - [Authenticate with ACR from AKS](https://docs.microsoft.com/en-us/azure/aks/cluster-container-registry-integration)

3. **Azure Database for PostgreSQL**:
   - [PostgreSQL Flexible Server](https://docs.microsoft.com/en-us/azure/postgresql/flexible-server/)
   - [Connection Security](https://docs.microsoft.com/en-us/azure/postgresql/concepts-ssl-connection-security)

4. **Azure Key Vault**:
   - [Key Vault Documentation](https://docs.microsoft.com/en-us/azure/key-vault/)
   - [Use Key Vault in Pipelines](https://docs.microsoft.com/en-us/azure/devops/pipelines/release/azure-key-vault)

### Azure DevOps Documentation

5. **Azure Pipelines**:
   - [YAML Schema Reference](https://docs.microsoft.com/en-us/azure/devops/pipelines/yaml-schema/)
   - [Template Expressions](https://docs.microsoft.com/en-us/azure/devops/pipelines/process/templates)
   - [Variable Groups](https://docs.microsoft.com/en-us/azure/devops/pipelines/library/variable-groups)

6. **Service Connections**:
   - [Service Connection Documentation](https://docs.microsoft.com/en-us/azure/devops/pipelines/library/service-endpoints)
   - [ARM Service Connection](https://docs.microsoft.com/en-us/azure/devops/pipelines/library/connect-to-azure)

7. **Self-Hosted Agents**:
   - [Self-Hosted Linux Agents](https://docs.microsoft.com/en-us/azure/devops/pipelines/agents/v2-linux)
   - [Agent Pools](https://docs.microsoft.com/en-us/azure/devops/pipelines/agents/pools-queues)

### Kubernetes Documentation

8. **Kubernetes Concepts**:
   - [Deployments](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)
   - [Services](https://kubernetes.io/docs/concepts/services-networking/service/)
   - [PersistentVolumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/)
   - [Namespaces](https://kubernetes.io/docs/concepts/overview/working-with-objects/namespaces/)

### Best Practices

9. **Security**:
   - [AKS Security Best Practices](https://docs.microsoft.com/en-us/azure/aks/operator-best-practices-cluster-security)
   - [Secrets Management](https://kubernetes.io/docs/concepts/security/secrets-good-practices/)

10. **DevOps**:
    - [CI/CD Best Practices](https://docs.microsoft.com/en-us/azure/architecture/example-scenario/apps/devops-dotnet-webapp)
    - [Infrastructure as Code](https://docs.microsoft.com/en-us/devops/deliver/what-is-infrastructure-as-code)

### Internal Documentation

11. **Project Documentation**:
    - Repository: `wealth-mentor-api`
    - Wiki: Azure DevOps Project Wiki
    - Runbooks: Confluence/SharePoint
    - Architecture Diagrams: Visio/Draw.io

12. **Support Contacts**:
    - **DevOps Team**: devops@company.com
    - **Database Team**: dba@company.com
    - **Security Team**: security@company.com
    - **On-Call Support**: +1-XXX-XXX-XXXX

### External Tools

13. **Monitoring & Logging**:
    - [Sentry Documentation](https://docs.sentry.io/)
    - [Azure Monitor](https://docs.microsoft.com/en-us/azure/azure-monitor/)
    - [Application Insights](https://docs.microsoft.com/en-us/azure/azure-monitor/app/app-insights-overview)

14. **Version Control**:
    - [Git Documentation](https://git-scm.com/doc)
    - [Azure Repos](https://docs.microsoft.com/en-us/azure/devops/repos/)

---

## Appendix

### A. Variable Group Templates

#### Template: wm-{environment}

```
# Infrastructure
selfhostedagent: <agent-pool-name>
armserviceconnection: <service-connection-name>
resourcegroup: <resource-group-name>
aksclustername: <aks-cluster-name>
k8sNamespace: wealth-mentor

# Container Registry
acrName: <acr-name>
imageName: wealth-mentor-api
imageTag: <version-tag>

# Database
dbserver: <postgres-server-fqdn>
dbdatabase: <database-name>
dbAdminUser: <admin-username>
dbAdminPassword: <admin-password> # Secured
dbUser: <app-username>
dbUserPassword: <app-password> # Secured
dbRole: <role-name>
dbSchema: <schema-name>
dropOldSchema: false

# Application Secrets (from Key Vault)
postgresql-password: <linked-to-key-vault>
sessionsecret: <linked-to-key-vault>
dataencryptionpassword: <linked-to-key-vault>
nodenv: development|production  # Key Vault secret name (mapped to NODE_ENV in K8s)
sentrydsn: <linked-to-key-vault>
sentrydsn: <linked-to-key-vault>
dev-wm-sec-spncsv: <linked-to-key-vault>
```

---

### B. Troubleshooting Commands

#### Database Troubleshooting:
```bash
# Test connectivity
psql -h <host> -U <user> -d <database> -c "SELECT version();"

# Check tables
psql -h <host> -U <user> -d <database> -c "\dt"

# Check schema
psql -h <host> -U <user> -d <database> -c "\dn"

# Check user permissions
psql -h <host> -U <user> -d <database> -c "\du"
```

#### Kubernetes Troubleshooting:
```bash
# Get all resources
kubectl get all -n wealth-mentor

# Describe pod
kubectl describe pod <pod-name> -n wealth-mentor

# Check logs
kubectl logs <pod-name> -n wealth-mentor

# Check events
kubectl get events -n wealth-mentor --sort-by='.lastTimestamp'

# Exec into pod
kubectl exec -it <pod-name> -n wealth-mentor -- /bin/bash

# Check secrets
kubectl get secrets -n wealth-mentor
kubectl describe secret wealth-mentor-secrets -n wealth-mentor
```

#### Pipeline Troubleshooting:
```bash
# Download pipeline logs
az pipelines runs show --id <run-id> --open

# Check variable group
az pipelines variable-group list --group-name wm-dev

# Check service connection
az devops service-endpoint list
```

---

### C. Deployment Checklist

**Pre-Deployment**:
- [ ] Environment parameter selected
- [ ] Variable group configured
- [ ] Service connections validated
- [ ] Agent pool available
- [ ] Database firewall rules updated
- [ ] Key Vault secrets current
- [ ] Container image built and pushed to ACR
- [ ] Approvals configured (if required)

**During Deployment**:
- [ ] Monitor pipeline execution
- [ ] Verify database connectivity
- [ ] Confirm secret creation
- [ ] Check pod startup
- [ ] Validate service endpoint

**Post-Deployment**:
- [ ] Application health check passed
- [ ] Database connections working
- [ ] Persistent volume mounted
- [ ] LoadBalancer IP assigned
- [ ] Logs verified for errors
- [ ] Sentry receiving events
- [ ] Documentation updated
- [ ] Stakeholders notified

---

### D. Glossary

| Term | Definition |
|------|------------|
| **ACR** | Azure Container Registry - Azure service for storing container images |
| **AKS** | Azure Kubernetes Service - Managed Kubernetes cluster in Azure |
| **ARM** | Azure Resource Manager - Deployment and management service for Azure |
| **CI/CD** | Continuous Integration/Continuous Deployment - Automated software delivery |
| **ConfigMap** | Kubernetes object for non-confidential configuration data |
| **DSN** | Data Source Name - Connection string for services like Sentry |
| **etcd** | Distributed key-value store used by Kubernetes |
| **ImagePullSecret** | Kubernetes secret for authenticating to container registries |
| **KQL** | Kusto Query Language - Query language for Azure Monitor |
| **LoadBalancer** | Kubernetes service type for external/internal load balancing |
| **Namespace** | Kubernetes virtual cluster for resource isolation |
| **PVC** | PersistentVolumeClaim - Request for storage in Kubernetes |
| **RBAC** | Role-Based Access Control - Permission management system |
| **Service Principal** | Azure AD identity for application authentication |
| **SSL/TLS** | Secure Sockets Layer/Transport Layer Security - Encryption protocols |

---

**Document Version**: 2.3.1  
**Last Updated**: December 4, 2025  
**Maintained By**: DevOps & Documentation Team  
**Next Review Date**: March 1, 2026

---

**END OF DOCUMENTATION**
