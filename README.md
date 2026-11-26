# AWS High Availability Web Application

## Project Overview
Designed and deployed a highly available web application using AWS services.

## AWS Services Used
- Amazon EC2
- Application Load Balancer (ALB)
- Auto Scaling Group (ASG)
- Target Groups
- Amazon VPC
- Security Groups
- AWS CLI
- Apache Web Server

## Architecture
Internet
   |
Application Load Balancer
   |
Target Group
   |
EC2 Instances (ap-south-1a / multiple AZs)
   |
Apache Web Server

## Implementation
1. Created security groups for ALB and EC2.
2. Configured EC2 web servers using user data.
3. Created an Application Load Balancer.
4. Configured target groups and health checks.
5. Created an Auto Scaling Group with desired capacity of 2.
6. Registered EC2 instances with the target group.
7. Tested automatic instance replacement.
8. Verified application access through ALB DNS.

## Testing Results

| Test | Result |
|---|---|
| EC2 health checks | Passed |
| ALB target health | Passed |
| ALB HTTP response | HTTP 200 OK |
| Auto Scaling replacement | Passed |
| Instance termination test | Passed |
| Website recovery after replacement | HTTP 200 OK |

## Self-Healing Test
An EC2 instance was stopped intentionally.

The Auto Scaling Group detected the unhealthy instance, terminated it, and launched a replacement instance.

After replacement and health checks, the website returned HTTP 200 OK through the Application Load Balancer.

Note: A temporary HTTP 504 was observed during the recovery process.

## Security
- ALB accepts HTTP traffic from the internet.
- EC2 HTTP traffic is restricted to the ALB security group.
- Environment configuration is excluded from Git.

## Region
Asia Pacific (Mumbai) - ap-south-1

## Author
Obuliraj
