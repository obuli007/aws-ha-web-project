#!/bin/bash
dnf update -y
dnf install -y httpd
systemctl enable httpd
systemctl start httpd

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
