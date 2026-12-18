# Architecture Decision Records

Add one file per decision using your own template (e.g. `0001-use-terraform.md`).

Suggested records for this project:

| # | Decision | Alternatives to discuss |
|---|---|---|
| 0001 | Infrastructure as Code with Terraform | AWS Console clicks, CloudFormation, CDK |
| 0002 | Install PrestaShop directly on EC2 (Apache + PHP) | Docker on EC2, ECS/Fargate, Lightsail |
| 0003 | Database on RDS, not on the app server | MySQL on the same EC2 (rejected by the brief) |
| 0004 | MySQL 8.4 (not 8.0) | 8.0 (paid Extended Support), MariaDB |
| 0005 | No NAT gateway, app in public subnet | NAT gateway, VPC endpoints |
| 0006 | Elastic IP and the AWS default DNS name | Route 53 + domain, ALB |
| 0007 | SSM Session Manager instead of SSH | Bastion host, key pair + port 22 |
| 0008 | Secrets in SSM Parameter Store | Secrets Manager (paid), user_data env vars |
| 0009 | GitHub Actions with OIDC | Stored IAM access keys, Jenkins, CodePipeline |
| 0010 | S3 remote state with native locking | Local state, S3 + DynamoDB lock table |
| 0011 | Pull-request plan, merge-to-apply workflow | Apply from laptop, apply on every push |
| 0012 | HTTP only (documented risk) | ACM + ALB, Let's Encrypt |
