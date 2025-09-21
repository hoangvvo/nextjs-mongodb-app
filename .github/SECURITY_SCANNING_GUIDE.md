# Security Scanning Guide

## Overview

This project implements a comprehensive security-first approach with automated scanning on every pull request. The security pipeline includes multiple layers of protection following OWASP Top 10 and industry best practices.

## 🔒 Security Scanning Pipeline

### Automated Scans on Every PR

When you create a pull request, the following security scans will automatically run:

#### 1. **SAST - Static Application Security Testing**

- **Tool**: GitHub CodeQL
- **Purpose**: Analyzes source code for security vulnerabilities
- **Coverage**: JavaScript/Node.js security patterns, injection flaws, XSS
- **Action Required**: Review and fix any identified code security issues

#### 2. **Dependency Vulnerability Scanning**

- **Tools**: Yarn Audit + Snyk
- **Purpose**: Scans npm dependencies for known vulnerabilities
- **Coverage**: All direct and transitive dependencies
- **Action Required**: Update vulnerable packages or add security patches

#### 3. **Secret Detection**

- **Tools**: TruffleHog + GitLeaks
- **Purpose**: Prevents accidental commit of secrets (API keys, tokens, passwords)
- **Coverage**: Git history and current changes
- **Action Required**: Remove any detected secrets and rotate compromised credentials

#### 4. **Container Image Security**

- **Tools**: Trivy + Docker Scout
- **Purpose**: Scans Docker images for OS and application vulnerabilities
- **Coverage**: Base image vulnerabilities, configuration issues
- **Action Required**: Update base images, fix critical/high severity issues

#### 5. **Infrastructure Security Compliance**

- **Tool**: Hadolint + Custom checks
- **Purpose**: Validates Dockerfile and infrastructure configuration
- **Coverage**: Container best practices, non-root users, minimal images
- **Action Required**: Follow infrastructure security recommendations

#### 6. **Security Headers Validation**

- **Purpose**: Ensures OWASP security headers are properly configured
- **Coverage**: CSP, HSTS, X-Frame-Options, etc.
- **Action Required**: Verify security headers in Next.js configuration

## 🚨 Addressing Security Issues

### Critical & High Severity Issues

- **Must be fixed** before PR can be merged
- Review the Security tab in GitHub for detailed reports
- Priority order: Secrets > Critical vulnerabilities > High vulnerabilities

### Medium & Low Severity Issues

- Should be addressed when possible
- Can be accepted with proper justification
- Consider security vs. functionality trade-offs

## 🛠️ Common Security Fixes

### Dependency Vulnerabilities

```bash
# Update vulnerable packages
yarn audit fix

# For packages that can't be auto-fixed
yarn upgrade [package-name]

# Check for security updates
yarn outdated
```

### Secret Detection Issues

1. Remove the secret from code immediately
2. Add to `.gitignore` or environment variables
3. Rotate the compromised secret/credential
4. Use AWS Secrets Manager for production secrets

### Container Security Issues

```dockerfile
# Use minimal base images
FROM node:18-alpine

# Don't run as root
RUN addgroup -g 1001 -S nodejs
RUN adduser -S nextjs -u 1001
USER nextjs

# Add health checks
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD curl -f http://localhost:3000/api/health || exit 1
```

## 🔧 Required GitHub Secrets

To enable all security features, configure these secrets in your repository:

```bash
# Optional: For enhanced Snyk scanning
SNYK_TOKEN=your_snyk_token_here

# Optional: For GitLeaks Pro features
GITLEAKS_LICENSE=your_gitleaks_license
```

## 📊 Security Metrics

The security pipeline provides:

- ✅ OWASP Top 10 coverage
- 🔍 Multi-layer vulnerability detection
- 📈 Security compliance reporting
- 🎯 Zero-trust security principles
- 🛡️ Defense-in-depth implementation

## 🚀 Best Practices

### For Developers

1. **Run security checks locally** before pushing
2. **Keep dependencies updated** regularly
3. **Never commit secrets** - use environment variables
4. **Follow secure coding practices** - input validation, output encoding
5. **Review security scan results** before requesting reviews

### For Reviewers

1. **Check security scan status** before approving PRs
2. **Verify critical issues are resolved**
3. **Ensure security best practices are followed**
4. **Review any security-related code changes carefully**

## 🆘 Getting Help

- **Security Issues**: Check the Security tab in GitHub for detailed reports
- **Build Failures**: Review the Actions tab for specific error messages
- **Questions**: Create an issue with the `security` label

## 📋 Compliance

This security pipeline helps meet:

- SOC 2 Type II controls
- OWASP security standards
- Container security best practices
- Cloud security compliance (AWS)

---

**Remember**: Security is everyone's responsibility. These automated scans are your first line of defense, but secure coding practices and security awareness are equally important.
