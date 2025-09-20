@echo off
setlocal enabledelayedexpansion

:: Secure deployment script for Next.js MongoDB Application (Windows)
:: This script handles environment-specific deployments with security validations

if "%~1"=="" (
    echo [ERROR] No environment specified.
    echo Usage: deploy.bat ^<environment^> [region] [account-id]
    echo Environments: dev, qa, preprod, prod
    exit /b 1
)

set ENVIRONMENT=%1
set AWS_REGION=%2
set AWS_ACCOUNT_ID=%3

if "%AWS_REGION%"=="" set AWS_REGION=us-east-2
if "%AWS_ACCOUNT_ID%"=="" set AWS_ACCOUNT_ID=YOUR_ACCOUNT_ID

:: Validate environment
if not "%ENVIRONMENT%"=="dev" if not "%ENVIRONMENT%"=="qa" if not "%ENVIRONMENT%"=="preprod" if not "%ENVIRONMENT%"=="prod" (
    echo [ERROR] Invalid environment: %ENVIRONMENT%
    echo Valid environments: dev, qa, preprod, prod
    exit /b 1
)

echo [INFO] Deploying to %ENVIRONMENT% environment

:: Set environment-specific variables
if "%ENVIRONMENT%"=="dev" (
    set TASK_DEFINITION_FILE=task-definition-dev.json
    set ECR_TAG=dev-latest
) else if "%ENVIRONMENT%"=="prod" (
    set TASK_DEFINITION_FILE=task-definition-prod.json
    set ECR_TAG=prod-latest
) else (
    set TASK_DEFINITION_FILE=task-definition.json
    set ECR_TAG=%ENVIRONMENT%-latest
)

echo [DEPLOY] Starting deployment to %ENVIRONMENT%

:: Security checks
echo [INFO] Running security checks...

:: Check if required tools are installed
where aws >nul 2>&1
if errorlevel 1 (
    echo [ERROR] AWS CLI is required but not installed. Aborting.
    exit /b 1
)

where docker >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Docker is required but not installed. Aborting.
    exit /b 1
)

:: Verify AWS credentials
aws sts get-caller-identity >nul 2>&1
if errorlevel 1 (
    echo [ERROR] AWS credentials not configured or invalid.
    exit /b 1
)

echo [INFO] AWS credentials verified

:: Security audit
echo [INFO] Running security audit...
where npm >nul 2>&1
if not errorlevel 1 (
    yarn run security:audit
    if errorlevel 1 (
        echo [WARNING] Security audit found issues. Review before deploying to production.
        if "%ENVIRONMENT%"=="prod" (
            set /p "CONTINUE=Continue with production deployment despite security issues? (y/N): "
            if /i not "!CONTINUE!"=="y" (
                echo [ERROR] Deployment aborted due to security issues.
                exit /b 1
            )
        )
    )
)

:: Check if task definition file exists
if not exist "%TASK_DEFINITION_FILE%" (
    echo [ERROR] Task definition file not found: %TASK_DEFINITION_FILE%
    exit /b 1
)

:: Update task definition with actual values
echo [INFO] Preparing task definition...
powershell -Command "(Get-Content '%TASK_DEFINITION_FILE%') -replace 'YOUR_ACCOUNT_ID', '%AWS_ACCOUNT_ID%' -replace 'YOUR_ECR_REGISTRY', '%AWS_ACCOUNT_ID%.dkr.ecr.%AWS_REGION%.amazonaws.com' | Set-Content 'temp-task-def.json'"

echo [INFO] Task definition prepared: temp-task-def.json

:: ECR login
echo [INFO] Logging into ECR...
aws ecr get-login-password --region %AWS_REGION% | docker login --username AWS --password-stdin %AWS_ACCOUNT_ID%.dkr.ecr.%AWS_REGION%.amazonaws.com

:: Build and tag image
echo [INFO] Building Docker image...
docker build -t nextjs-mongodb-app:%ECR_TAG% .

:: Tag for ECR
set ECR_REPO_URI=%AWS_ACCOUNT_ID%.dkr.ecr.%AWS_REGION%.amazonaws.com/nextjs-mongodb-app
docker tag nextjs-mongodb-app:%ECR_TAG% %ECR_REPO_URI%:%ECR_TAG%

:: Push to ECR
echo [INFO] Pushing image to ECR...
docker push %ECR_REPO_URI%:%ECR_TAG%

:: Register task definition
echo [INFO] Registering task definition...
for /f "tokens=*" %%i in ('aws ecs register-task-definition --region %AWS_REGION% --cli-input-json file://temp-task-def.json --query "taskDefinition.taskDefinitionArn" --output text') do set TASK_DEF_ARN=%%i

if "%TASK_DEF_ARN%"=="" (
    echo [ERROR] Failed to register task definition
    exit /b 1
)

echo [INFO] Task definition registered: %TASK_DEF_ARN%

:: Update service (if service name is provided)
if not "%SERVICE_NAME%"=="" (
    echo [INFO] Updating ECS service: %SERVICE_NAME%
    aws ecs update-service --region %AWS_REGION% --cluster %CLUSTER_NAME% --service %SERVICE_NAME% --task-definition %TASK_DEF_ARN%

    echo [INFO] Waiting for service to become stable...
    aws ecs wait services-stable --region %AWS_REGION% --cluster %CLUSTER_NAME% --services %SERVICE_NAME%

    echo [INFO] Service updated successfully!
) else (
    echo [WARNING] SERVICE_NAME not provided. Manual service update required.
    echo Task Definition ARN: %TASK_DEF_ARN%
)

:: Cleanup
del temp-task-def.json 2>nul

:: Final security reminder
echo [DEPLOY] Deployment completed successfully!
echo [INFO] Environment: %ENVIRONMENT%
echo [INFO] Region: %AWS_REGION%
echo [INFO] Task Definition: %TASK_DEF_ARN%

if "%ENVIRONMENT%"=="prod" (
    echo [WARNING] Production deployment completed. Monitor application health and security logs.
)

echo [INFO] Remember to:
echo [INFO] 1. Verify application health at the load balancer endpoint
echo [INFO] 2. Check CloudWatch logs for any errors
echo [INFO] 3. Monitor security alerts and metrics
echo [INFO] 4. Update DNS records if required

endlocal
exit /b 0
