#!/bin/bash

# Secure deployment script for Next.js MongoDB Application
# This script handles environment-specific deployments with security validations

set -e  # Exit on any error
set -u  # Exit on undefined variables

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_header() {
    echo -e "${BLUE}[DEPLOY]${NC} $1"
}

# Check if environment is provided
if [ $# -eq 0 ]; then
    print_error "No environment specified."
    echo "Usage: ./deploy.sh <environment> [region] [account-id]"
    echo "Environments: dev, qa, preprod, prod"
    exit 1
fi

ENVIRONMENT=$1
AWS_REGION=${2:-us-east-2}
AWS_ACCOUNT_ID=${3:-YOUR_ACCOUNT_ID}

# Validate environment
case $ENVIRONMENT in
    dev|qa|preprod|prod)
        print_status "Deploying to $ENVIRONMENT environment"
        ;;
    *)
        print_error "Invalid environment: $ENVIRONMENT"
        echo "Valid environments: dev, qa, preprod, prod"
        exit 1
        ;;
esac

# Set environment-specific variables
case $ENVIRONMENT in
    dev)
        TASK_DEFINITION_FILE="task-definition-dev.json"
        ECR_TAG="dev-latest"
        ;;
    qa)
        TASK_DEFINITION_FILE="task-definition.json"
        ECR_TAG="qa-latest"
        ;;
    preprod)
        TASK_DEFINITION_FILE="task-definition.json"
        ECR_TAG="preprod-latest"
        ;;
    prod)
        TASK_DEFINITION_FILE="task-definition-prod.json"
        ECR_TAG="prod-latest"
        ;;
esac

print_header "Starting deployment to $ENVIRONMENT"

# Security checks
print_status "Running security checks..."

# Check if required tools are installed
command -v aws >/dev/null 2>&1 || { print_error "AWS CLI is required but not installed. Aborting."; exit 1; }
command -v docker >/dev/null 2>&1 || { print_error "Docker is required but not installed. Aborting."; exit 1; }
command -v jq >/dev/null 2>&1 || { print_error "jq is required but not installed. Aborting."; exit 1; }

# Verify AWS credentials
if ! aws sts get-caller-identity >/dev/null 2>&1; then
    print_error "AWS credentials not configured or invalid."
    exit 1
fi

print_status "AWS credentials verified"

# Security audit
print_status "Running security audit..."
if command -v npm >/dev/null 2>&1; then
    yarn run security:audit || {
        print_warning "Security audit found issues. Review before deploying to production."
        if [ "$ENVIRONMENT" = "prod" ]; then
            read -p "Continue with production deployment despite security issues? (y/N): " -n 1 -r
            echo
            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                print_error "Deployment aborted due to security issues."
                exit 1
            fi
        fi
    }
fi

# Check if task definition file exists
if [ ! -f "$TASK_DEFINITION_FILE" ]; then
    print_error "Task definition file not found: $TASK_DEFINITION_FILE"
    exit 1
fi

# Update task definition with actual values
print_status "Preparing task definition..."
TEMP_TASK_DEF=$(mktemp)
sed "s/YOUR_ACCOUNT_ID/$AWS_ACCOUNT_ID/g; s/YOUR_ECR_REGISTRY/$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/g" "$TASK_DEFINITION_FILE" > "$TEMP_TASK_DEF"

print_status "Task definition prepared: $TEMP_TASK_DEF"

# ECR login
print_status "Logging into ECR..."
aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com

# Build and tag image
print_status "Building Docker image..."
docker build -t nextjs-mongodb-app:$ECR_TAG .

# Tag for ECR
ECR_REPO_URI="$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/nextjs-mongodb-app"
docker tag nextjs-mongodb-app:$ECR_TAG $ECR_REPO_URI:$ECR_TAG

# Security scan of the image
print_status "Running container security scan..."
if command -v trivy >/dev/null 2>&1; then
    trivy image --severity HIGH,CRITICAL $ECR_REPO_URI:$ECR_TAG || {
        print_warning "Container security scan found HIGH/CRITICAL vulnerabilities."
        if [ "$ENVIRONMENT" = "prod" ]; then
            read -p "Continue with production deployment despite vulnerabilities? (y/N): " -n 1 -r
            echo
            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                print_error "Deployment aborted due to security vulnerabilities."
                exit 1
            fi
        fi
    }
else
    print_warning "Trivy not installed. Skipping container security scan."
fi

# Push to ECR
print_status "Pushing image to ECR..."
docker push $ECR_REPO_URI:$ECR_TAG

# Register task definition
print_status "Registering task definition..."
TASK_DEF_ARN=$(aws ecs register-task-definition \
    --region $AWS_REGION \
    --cli-input-json file://$TEMP_TASK_DEF \
    --query 'taskDefinition.taskDefinitionArn' \
    --output text)

if [ -z "$TASK_DEF_ARN" ]; then
    print_error "Failed to register task definition"
    exit 1
fi

print_status "Task definition registered: $TASK_DEF_ARN"

# Update service (if service name is provided)
if [ ! -z "${SERVICE_NAME:-}" ]; then
    print_status "Updating ECS service: $SERVICE_NAME"
    aws ecs update-service \
        --region $AWS_REGION \
        --cluster $CLUSTER_NAME \
        --service $SERVICE_NAME \
        --task-definition $TASK_DEF_ARN

    print_status "Waiting for service to become stable..."
    aws ecs wait services-stable \
        --region $AWS_REGION \
        --cluster $CLUSTER_NAME \
        --services $SERVICE_NAME

    print_status "Service updated successfully!"
else
    print_warning "SERVICE_NAME not provided. Manual service update required."
    echo "Task Definition ARN: $TASK_DEF_ARN"
fi

# Cleanup
rm -f "$TEMP_TASK_DEF"

# Final security reminder
print_header "Deployment completed successfully!"
print_status "Environment: $ENVIRONMENT"
print_status "Region: $AWS_REGION"
print_status "Task Definition: $TASK_DEF_ARN"

if [ "$ENVIRONMENT" = "prod" ]; then
    print_warning "Production deployment completed. Monitor application health and security logs."
fi

print_status "Remember to:"
print_status "1. Verify application health at the load balancer endpoint"
print_status "2. Check CloudWatch logs for any errors"
print_status "3. Monitor security alerts and metrics"
print_status "4. Update DNS records if required"

exit 0
