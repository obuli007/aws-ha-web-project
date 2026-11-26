
cat > README.md <<'EOF'
# AWS High Availability Web Application with Auto Scaling

**Author:** Obuliraj  
**AWS Region:** ap-south-1 (Mumbai)  
**Project Type:** Cloud / AWS / DevOps  
**Status:** Implementation and testing completed

---

## 1. Project Overview

This project demonstrates how to deploy a highly available web application using AWS.

The application runs on Amazon EC2 instances behind an Application Load Balancer (ALB). An Auto Scaling Group (ASG) maintains the required EC2 capacity and automatically replaces unhealthy instances.

The project includes:
- Application Load Balancer
- EC2 instances
- Auto Scaling Group
- Target Group and health checks
- Security Groups
- Apache web server
- Automatic instance replacement
- Failover and recovery testing

## 2. Architecture

```text
                    Internet
                       |
                       v
             Application Load Balancer
                       |
                       v
                 Target Group
                       |
              -------------------
              |                 |
              v                 v
          EC2 Instance 1    EC2 Instance 2
              |                 |
              v                 v
          Apache Server     Apache Server
              |                 |
              -------------------
                       |
                       v
              Auto Scaling Group
              Maintains 2 instances
```

**Architecture explanation:**

1. Users access the application through the ALB DNS name.
2. ALB receives HTTP traffic on port 80.
3. ALB forwards requests to healthy EC2 targets.
4. EC2 instances run Apache web servers.
5. Target Group health checks monitor instance health.
6. ASG maintains the desired capacity and replaces unhealthy instances.

## 3. AWS Services Used

| Service | Purpose |
|---|---|
| Amazon EC2 | Hosts the web application |
| Application Load Balancer | Distributes incoming HTTP traffic |
| Target Group | Registers EC2 instances and performs health checks |
| Auto Scaling Group | Maintains EC2 capacity and replaces unhealthy instances |
| Launch Template | Defines EC2 launch configuration |
| VPC | Provides network isolation |
| Security Groups | Controls inbound traffic |
| AWS CLI | Creates and manages AWS resources |

## 4. Project Files

```text
aws-ha-web-project/
|
|-- scripts/
|   |-- 01-create-sg.sh
|
|-- user-data/
|   |-- web-server.sh
|
|-- screenshots/
|
|-- userdata.sh
|-- README.md
|-- .gitignore
|-- project.env
```

**File explanations:**

- `scripts/01-create-sg.sh` - Creates ALB and EC2 Security Groups.
- `user-data/web-server.sh` - Installs and configures Apache.
- `userdata.sh` - EC2 bootstrap script used for web server setup.
- `project.env` - Stores local AWS project configuration. Never upload this file to GitHub.
- `screenshots/` - Reserved for project screenshots.

## 5. Step-by-Step Implementation

### Step 1: AWS CLI and environment configuration

AWS CLI was used to communicate with AWS services.

Important environment variables:

```bash
REGION="ap-south-1"
```

The project configuration was stored in `project.env`.

The following command loads the environment variables:

```bash
source project.env
```

**Why?**

It allows multiple scripts and AWS CLI commands to reuse the same configuration without repeatedly typing resource IDs.

### Step 2: Create Security Groups

Script used:

```bash
bash scripts/01-create-sg.sh
```

Inside the script:

```bash
source project.env
```

Loads VPC and region configuration.

```bash
aws ec2 create-security-group \
  --region "$REGION" \
  --group-name "ha-project-alb-sg" \
  --description "Allow HTTP traffic from internet" \
  --vpc-id "$VPC_ID" \
  --query 'GroupId' \
  --output text
```

**Purpose:** Creates a Security Group for the Application Load Balancer.

```bash
aws ec2 authorize-security-group-ingress \
  --region "$REGION" \
  --group-id "$ALB_SG_ID" \
  --protocol tcp \
  --port 80 \
  --cidr 0.0.0.0/0
```

**Purpose:** Allows incoming HTTP traffic on port 80 from the internet.

Next, the EC2 Security Group:

```bash
aws ec2 create-security-group \
  --region "$REGION" \
  --group-name "ha-project-ec2-sg" \
  --description "Allow HTTP only from ALB" \
  --vpc-id "$VPC_ID" \
  --query 'GroupId' \
  --output text
```

**Purpose:** Creates a separate Security Group for EC2 instances.

```bash
aws ec2 authorize-security-group-ingress \
  --region "$REGION" \
  --group-id "$EC2_SG_ID" \
  --protocol tcp \
  --port 80 \
  --source-group "$ALB_SG_ID"
```

**Purpose:** Allows HTTP traffic to EC2 only from the ALB Security Group.

This follows the principle of restricting direct access to backend instances.

### Step 3: Configure Apache Web Server

File: `user-data/web-server.sh`

```bash
#!/bin/bash

dnf update -y
dnf install -y httpd
systemctl enable httpd
systemctl start httpd
```

**Command explanation:**

- `dnf update -y` - Updates installed packages.
- `dnf install -y httpd` - Installs Apache HTTP Server.
- `systemctl enable httpd` - Enables Apache at system startup.
- `systemctl start httpd` - Starts Apache immediately.

The script creates the website:

```bash
cat > /var/www/html/index.html <<'HTML'
<!DOCTYPE html>
<html>
<head>
<title>AWS High Availability Project</title>
</head>
<body>
<h1>AWS High Availability Web Project</h1>
<h2>Web Server is Running Successfully!</h2>
<p>Deployed using Amazon EC2, Application Load Balancer and Target Groups.</p>
</body>
</html>
HTML
```

**Purpose:** Creates the HTML page served by Apache.

### Step 4: Create Launch Template

The EC2 Launch Template used in this project:

```text
ha-project-lt
```

Launch Template configuration includes:
- Amazon Machine Image (AMI)
- Instance type: t3.micro
- Security Group
- User Data configuration
- EC2 launch settings

The User Data script is encoded using:

```bash
USER_DATA=$(base64 -w 0 userdata.sh)
```

**Purpose:** Converts the bootstrap script into Base64 format for use in EC2 launch configuration.

The AWS CLI `create-launch-template` operation creates the reusable EC2 launch configuration.

### Step 5: Create Target Group

Target Group:

```text
ha-project-tg
```

Target Group configuration:
- Protocol: HTTP
- Port: 80
- Health check protocol: HTTP
- Health check path: /

**Purpose:** Registers EC2 instances and checks whether the web servers are responding.

Target health verification:

```bash
aws elbv2 describe-target-health \
  --region "$REGION" \
  --target-group-arn "$TG_ARN" \
  --output table
```

**Purpose:** Displays registered targets and their health status.

Possible states include:
- healthy
- unhealthy
- initial
- draining

### Step 6: Configure Application Load Balancer

Load Balancer:

```text
ha-project-alb
```

The ALB was configured with:
- Internet-facing access
- HTTP listener on port 80
- Target Group forwarding
- ALB Security Group
- Multiple Availability Zone subnets

ALB DNS:

```text
ha-project-alb-1516997071.ap-south-1.elb.amazonaws.com
```

Verify Load Balancer:

```bash
aws elbv2 describe-load-balancers \
  --names ha-project-alb \
  --region "$REGION" \
  --query 'LoadBalancers[0].DNSName' \
  --output text
```

**Purpose:** Retrieves the DNS name used to access the application.

### Step 7: Configure Auto Scaling Group

Auto Scaling Group:

```text
ha-project-asg
```

Launch Template:

```text
ha-project-lt
```

Target Group:

```text
ha-project-tg
```

The ASG was configured to maintain a desired capacity of 2 instances, with a maximum capacity of 3 during the project setup.

EC2 instances were attached to the Auto Scaling Group:

```bash
aws autoscaling attach-instances \
  --auto-scaling-group-name ha-project-asg \
  --instance-ids i-083e0b31c0f86c5dc i-0c363fe2b5ce0c44a \
  --region "$REGION"
```

**Purpose:** Attaches the existing EC2 instances to the Auto Scaling Group.

Verify Auto Scaling Group:

```bash
aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names ha-project-asg \
  --region "$REGION" \
  --query "AutoScalingGroups[0].Instances[*].[InstanceId,LifecycleState,HealthStatus]" \
  --output table
```

**Purpose:** Checks instance IDs, lifecycle states and health status.

### Step 8: Test Application Through ALB

HTTP response test:

```bash
curl -I http://ha-project-alb-1516997071.ap-south-1.elb.amazonaws.com
```

**Purpose:** Checks whether the application responds through the ALB.

Expected response:

```text
HTTP/1.1 200 OK
```

Send multiple requests:

```bash
for i in {1..10}; do
  curl -s http://ha-project-alb-1516997071.ap-south-1.elb.amazonaws.com | head -c 100
  echo
done
```

**Purpose:** Sends repeated HTTP requests through the ALB and checks that the application responds.

Note: Identical HTML responses do not independently prove which EC2 instance handled each request.

### Step 9: Test Auto Scaling Self-Healing

An existing EC2 instance was intentionally terminated without decreasing desired capacity.

Command:

```bash
aws autoscaling terminate-instance-in-auto-scaling-group \
  --instance-id i-083e0b31c0f86c5dc \
  --no-should-decrement-desired-capacity \
  --region "$REGION"
```

**Purpose:**

- Terminates the selected instance.
- Keeps the ASG desired capacity unchanged.
- Allows ASG to launch a replacement instance.

Scaling activity verification:

```bash
aws autoscaling describe-scaling-activities \
  --auto-scaling-group-name ha-project-asg \
  --max-items 5 \
  --region "$REGION" \
  --output table
```

**Purpose:** Displays recent launch and termination activities.

The replacement instance was launched successfully and the ASG returned to two healthy instances.

### Step 10: Test Failover and Recovery

A second test intentionally stopped an EC2 instance:

```bash
aws ec2 stop-instances \
  --instance-ids i-03b1a01bd72e2ff22 \
  --region "$REGION"
```

**Purpose:** Simulates an instance failure and checks ASG recovery.

The ASG detected the unhealthy instance and launched a replacement.

The ALB initially returned:

```text
HTTP/1.1 504 Gateway Time-out
```

This was observed during the recovery process.

After replacement and recovery, the same ALB returned:

```text
HTTP/1.1 200 OK
```

**Result:** Application recovery was verified after the replacement instance became healthy.

### Step 11: Final Health Verification

```bash
aws elbv2 describe-target-health \
  --region "$REGION" \
  --target-group-arn "$TG_ARN" \
  --query 'TargetHealthDescriptions[*].[Target.Id,Target.Port,TargetHealth.State,TargetHealth.Reason]' \
  --output table
```

**Purpose:** Confirms that both EC2 instances are healthy targets.

The final ASG verification confirmed two instances in:

```text
InService
Healthy
```

---

## 6. Testing Results

| Test | Observed result |
|---|---|
| Apache web server | Successful |
| ALB DNS access | Successful |
| HTTP response | 200 OK |
| Target Group health | Both targets healthy |
| ASG desired capacity | 2 |
| Instance termination test | Replacement launched |
| Instance stop test | Unhealthy instance replaced |
| Recovery after replacement | HTTP 200 OK |
| Temporary recovery interruption | HTTP 504 observed |

## 7. Git and GitHub Commands

Initialize repository:

```bash
git init
```

**Purpose:** Initializes local Git version control.

Stage project files:

```bash
git add README.md .gitignore scripts/ user-data/ userdata.sh screenshots/
```

**Purpose:** Adds project files to the Git staging area.

Check staged files:

```bash
git status
```

**Purpose:** Displays staged and unstaged changes.

Commit changes:

```bash
git commit -m "Complete AWS High Availability and Auto Scaling project"
```

**Purpose:** Saves the staged changes as a Git commit.

Rename branch:

```bash
git branch -M main
```

**Purpose:** Uses main as the primary branch.

Connect GitHub:

```bash
git remote add origin https://github.com/obuli007/aws-ha-web-project.git
```

**Purpose:** Connects the local repository to GitHub.

Push project:

```bash
git push -u origin main
```

**Purpose:** Uploads the local main branch to GitHub and configures upstream tracking.

GitHub Repository:

https://github.com/obuli007/aws-ha-web-project

## 8. Security Best Practices

- ALB accepts public HTTP traffic on port 80.
- EC2 allows HTTP only from the ALB Security Group.
- Environment configuration is excluded from Git.
- PEM and private key files are excluded from Git.
- AWS access keys and secrets must never be committed to GitHub.

The `.gitignore` file includes:

```text
project.env
*.pem
*.key
.aws/
credentials
__pycache__/
```

## 9. Skills Learned

- AWS EC2 provisioning
- VPC and Security Group configuration
- Apache web server deployment
- EC2 User Data
- Launch Templates
- Application Load Balancer
- Target Group health checks
- Auto Scaling Groups
- AWS CLI automation
- Self-healing and failover testing
- Git and GitHub

## 10. Conclusion

Successfully implemented an AWS High Availability web application using EC2, Application Load Balancer and Auto Scaling Group.

Tested automatic EC2 replacement after intentional instance termination and stop operations.

Verified application recovery through the ALB using HTTP 200 OK.

This project demonstrates practical understanding of AWS infrastructure, load balancing, health monitoring, auto scaling and cloud availability.

---

**Project by Obuliraj**
EOF
