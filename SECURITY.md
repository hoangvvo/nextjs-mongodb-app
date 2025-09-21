# Security

## Pre-commit Secret Detection

This project uses **Secretlint** with **Husky** to automatically detect and prevent secrets from being committed to the repository.

### How it works

1. **Husky** manages Git hooks for this project
2. **Secretlint** scans staged files for potential secrets (API keys, passwords, tokens, etc.)
3. **lint-staged** ensures only staged files are checked for performance
4. If secrets are detected, the commit is automatically blocked

### What gets detected

The setup uses `@secretlint/secretlint-rule-preset-recommend` which detects:

- AWS Access Keys and Secret Keys
- GitHub Personal Access Tokens
- Slack Bot Tokens and User Tokens
- API Keys (various formats)
- Database connection strings
- Basic Auth credentials
- Private keys
- And many more...

### Setup (for new team members)

The pre-commit hook is automatically installed when you run:

```bash
yarn install
```

The `prepare` script in `package.json` ensures Husky is set up correctly.

### Testing the setup

To verify the secret detection is working:

1. Create a test file with a fake secret:

   ```javascript
   const API_KEY = 'ghp_1234567890abcdef1234567890abcdef12345678'; // secretlint-disable-line
   ```

2. Try to commit it:

   ```bash
   git add test-file.js
   git commit -m "test commit"
   ```

3. The commit should be blocked with an error message showing the detected secret.

### Bypassing the hook (emergency only)

If you absolutely need to commit despite the warning (not recommended):

```bash
git commit -m "your message" --no-verify
```

**⚠️ Warning**: Only use `--no-verify` in emergencies and ensure you're not actually committing real secrets.

### Configuration

- **Secretlint config**: `.secretlintrc.json`
- **Secretlint ignore patterns**: `.secretlintignore`
- **Pre-commit hook**: `.husky/pre-commit`
- **Staged file rules**: `lint-staged` section in `package.json`

### Ignored Files

The setup automatically ignores files from your `.gitignore` using `.secretlintignore`:

- Environment files (`.env*`)
- Node modules and dependencies
- Build outputs (`.next`, `build/`, `dist/`)
- Log files
- Coverage reports
- And more...

You can add additional patterns to `.secretlintignore` if needed.

### Performance

The setup is optimized for performance:

- Only staged files are scanned (not the entire repository)
- Uses `npx --no-install` to avoid unnecessary package resolution
- Secretlint is fast and designed for pre-commit usage

### Manual secret scanning

You can manually scan for secrets anytime:

```bash
# Scan all files
yarn run security:secrets

# Scan specific files
npx secretlint "path/to/files/**/*"

# Scan with different output format
npx secretlint --format json "**/*"
```

### Troubleshooting

#### Pre-commit hook not running

```bash
# Reinstall Husky hooks
npx husky install
```

#### False positives

**Option 1: Disable specific lines**
Add a comment to ignore a specific line:

```javascript
const API_KEY = 'not-a-real-secret'; // secretlint-disable-line
```

**Option 2: Add to ignore file**
Add patterns to `.secretlintignore`:

```
# Ignore specific files
config/test-data.js
# Ignore file patterns
**/mock-*.js
```

**Option 3: Configure rules**
Edit `.secretlintrc.json` to add rule-specific exceptions:

```json
{
  "rules": [
    {
      "id": "@secretlint/secretlint-rule-preset-recommend",
      "rules": [
        {
          "id": "@secretlint/secretlint-rule-github",
          "options": {
            "allows": ["your-false-positive-pattern"]
          }
        }
      ]
    }
  ]
}
```

## Environment Variables

Always use `.env.local` for sensitive environment variables. This file is already in `.gitignore` and will not be committed.

Example `.env.local`:

```
MONGODB_URI=your_connection_string
NEXTAUTH_SECRET=your_secret
CLOUDINARY_API_SECRET=your_api_secret
```
