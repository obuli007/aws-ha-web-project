#!/bin/bash
set -e

source project.env

echo "Creating ALB Security Group..."

ALB_SG_ID=$(aws ec2 create-security-group \
  --region "$REGION" \
  --group-name "ha-project-alb-sg" \
  --description "Allow HTTP traffic from internet" \
  --vpc-id "$VPC_ID" \
  --query 'GroupId' \
  --output text)

echo "ALB Security Group: $ALB_SG_ID"

aws ec2 authorize-security-group-ingress \
  --region "$REGION" \
  --group-id "$ALB_SG_ID" \
  --protocol tcp \
  --port 80 \
  --cidr 0.0.0.0/0

echo "Creating EC2 Security Group..."

EC2_SG_ID=$(aws ec2 create-security-group \
  --region "$REGION" \
  --group-name "ha-project-ec2-sg" \
  --description "Allow HTTP only from ALB" \
  --vpc-id "$VPC_ID" \
  --query 'GroupId' \
  --output text)

echo "EC2 Security Group: $EC2_SG_ID"

aws ec2 authorize-security-group-ingress \
  --region "$REGION" \
  --group-id "$EC2_SG_ID" \
  --protocol tcp \
  --port 80 \
  --source-group "$ALB_SG_ID"

cat >> project.env <<EOF
ALB_SG_ID="$ALB_SG_ID"
EC2_SG_ID="$EC2_SG_ID"
EOF

echo "Security Groups created successfully!"
