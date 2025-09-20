# Deployment Guide - Next.js MongoDB Application

## 🚀 Quick Start

### Prerequisites

- AWS CLI configured with appropriate permissions
- Docker installed and running
- Node.js 18+ installed
- ECR repository created in AWS

### Environment Setup

1. Copy `environment.example` to `.env.local`
2. Update environment variables with your values
3. Ensure MongoDB is accessible from your deployment environment

### Deploy Commands

```bash
# Development environment
./deploy.sh dev

# Production environment
./deploy.sh prod us-east-2 123456789012

# Windows users
deploy.bat prod us-east-2 123456789012
```

## 📋 Pre-Deployment Checklist

### Security Validation

- [ ] Run security audit: `yarn run security:check`
- [ ] Verify all secrets are in AWS Secrets Manager
- [ ] Container security scan passed
- [ ] No hardcoded credentials in code

### Infrastructure Requirements

- [ ] ECR repository created
- [ ] ECS cluster configured
- [ ] IAM roles created (task + execution)
- [ ] VPC and security groups configured
- [ ] Load balancer set up (optional)

### Environment Variables in AWS Secrets Manager

Create the following secrets in AWS Secrets Manager:

#### Development Environment

- `/dev/nextjs-mongodb-app/mongodb-uri`
- `/dev/nextjs-mongodb-app/web-uri`
- `/dev/nextjs-mongodb-app/jwt-secret`
- `/dev/nextjs-mongodb-app/session-secret`
- `/dev/nextjs-mongodb-app/nextauth-secret`
- `/dev/nextjs-mongodb-app/cloudinary` (optional)
- `/dev/nextjs-mongodb-app/nodemailer` (optional)

#### Production Environment

- `/prod/nextjs-mongodb-app/mongodb-uri`
- `/prod/nextjs-mongodb-app/web-uri`
- `/prod/nextjs-mongodb-app/jwt-secret`
- `/prod/nextjs-mongodb-app/session-secret`
- `/prod/nextjs-mongodb-app/nextauth-secret`
- `/prod/nextjs-mongodb-app/cloudinary` (optional)
- `/prod/nextjs-mongodb-app/nodemailer` (optional)

## 🔧 Manual Deployment Steps

### 1. Build and Push Image

```bash
# Login to ECR
aws ecr get-login-password --region us-east-2 | docker login --username AWS --password-stdin YOUR_ACCOUNT_ID.dkr.ecr.us-east-2.amazonaws.com

# Build image
docker build -t nextjs-mongodb-app .

# Tag for ECR
docker tag nextjs-mongodb-app:latest YOUR_ACCOUNT_ID.dkr.ecr.us-east-2.amazonaws.com/nextjs-mongodb-app:prod-latest

# Push to ECR
docker push YOUR_ACCOUNT_ID.dkr.ecr.us-east-2.amazonaws.com/nextjs-mongodb-app:prod-latest
```

### 2. Register Task Definition

```bash
# Update task-definition-prod.json with your account ID and region
# Then register it
aws ecs register-task-definition --cli-input-json file://task-definition-prod.json
```

### 3. Create or Update Service

```bash
# Create service (first time)
aws ecs create-service \
  --cluster your-cluster-name \
  --service-name nextjs-mongodb-app \
  --task-definition nextjs-mongodb-app:1 \
  --desired-count 2 \
  --network-configuration "awsvpcConfiguration={subnets=[subnet-xxx,subnet-yyy],securityGroups=[sg-xxx],assignPublicIp=ENABLED}"

# Update service (subsequent deployments)
aws ecs update-service \
  --cluster your-cluster-name \
  --service nextjs-mongodb-app \
  --task-definition nextjs-mongodb-app:2
```

## 🔍 CI/CD Pipeline

The GitHub Actions workflow (`.github/workflows/main.yml`) automatically:

1. **Security Scanning**: Runs SAST, dependency scan, and container scan
2. **Building**: Creates Docker image with security hardening
3. **Testing**: Validates container security
4. **Deployment**: Pushes to ECR and registers task definition

### Triggering Deployment

Push to the following branches triggers automatic deployment:

- `integration` → dev environment
- `develop` → qa environment
- `release` → preprod environment
- `v2` → prod environment

## 📊 Monitoring & Health Checks

### Application Health

- Health endpoint: `GET /api/health`
- Container health checks every 30 seconds
- ECS service monitoring

### Security Monitoring

- CloudWatch logs for security events
- Container security scanning in CI/CD
- Dependency vulnerability tracking

### Logs

```bash
# View application logs
aws logs get-log-events \
  --log-group-name /aws/ecs/container/prod/nextjs-mongodb-app \
  --log-stream-name nextjs/nextjs-mongodb-app/container-id
```

## 🛡️ Security Configuration

### Container Security

- Non-root user (1001:1001)
- Minimal Alpine base image
- Security updates automated
- Read-only root filesystem (configurable)

### Network Security

- VPC networking with awsvpc mode
- Security groups restrict access
- Internal communication only

### Secrets Management

- All secrets in AWS Secrets Manager
- Runtime secret injection
- No hardcoded credentials

## 🐛 Troubleshooting

### Common Issues

#### Container Won't Start

```bash
# Check container logs
aws logs describe-log-streams --log-group-name /aws/ecs/container/prod/nextjs-mongodb-app

# Check task definition
aws ecs describe-task-definition --task-definition nextjs-mongodb-app
```

#### Health Check Failures

- Verify `/api/health` endpoint is accessible
- Check if all environment variables are set
- Ensure database connectivity

#### Deployment Stuck

```bash
# Check service events
aws ecs describe-services --cluster your-cluster --services nextjs-mongodb-app

# Check running tasks
aws ecs list-tasks --cluster your-cluster --service-name nextjs-mongodb-app
```

### Environment Variables Missing

1. Verify secrets exist in AWS Secrets Manager
2. Check IAM permissions for execution role
3. Validate secret ARN format in task definition

### Security Scan Failures

1. Run local security scan: `yarn run security:audit`
2. Update dependencies: `yarn run security:audit-fix`
3. Review and fix container vulnerabilities

## 📚 Additional Resources

- [AWS ECS Documentation](https://docs.aws.amazon.com/ecs/)
- [Docker Security Best Practices](https://docs.docker.com/develop/security-best-practices/)
- [Next.js Deployment Documentation](https://nextjs.org/docs/deployment)
- [OWASP Security Guidelines](https://owasp.org/www-project-top-ten/)

## 🆘 Support

For deployment issues:

1. Check this documentation
2. Review CloudWatch logs
3. Contact DevOps team
4. Create issue in repository

---

**Last Updated**: December 2024
**Version**: 1.0
**Owner**: DevOps Team
