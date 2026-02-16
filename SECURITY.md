# Security Policy

## Supported Versions

We release patches for security vulnerabilities in the following versions:

| Version | Supported          |
| ------- | ------------------ |
| 0.9.x   | :white_check_mark: |
| < 0.9   | :x:                |

## Reporting a Vulnerability

We take the security of FlowDriver seriously. If you believe you have found a security vulnerability, please report it to us as described below.

### Please Do Not

- Open a public GitHub issue for security vulnerabilities
- Disclose the vulnerability publicly before it has been addressed

### Please Do

**Report security vulnerabilities via GitHub Security Advisories:**

1. Go to the [Security](https://github.com/misha-armatura/flowdriver/security) tab
2. Click "Report a vulnerability"
3. Fill out the form with details about the vulnerability

**Or email directly:**

Send an email to: [security contact email - to be added]

### What to Include

Please include the following information in your report:

- Type of vulnerability (e.g., buffer overflow, SQL injection, cross-site scripting, etc.)
- Full paths of source file(s) related to the vulnerability
- Location of the affected source code (tag/branch/commit or direct URL)
- Step-by-step instructions to reproduce the issue
- Proof-of-concept or exploit code (if possible)
- Impact of the issue, including how an attacker might exploit it

### Response Timeline

- **Initial Response**: Within 48 hours
- **Confirmation**: Within 5 business days
- **Fix Timeline**: Depends on severity
  - Critical: Within 7 days
  - High: Within 30 days
  - Medium: Within 90 days
  - Low: Next regular release

### Disclosure Policy

- We will confirm receipt of your vulnerability report
- We will send you regular updates about our progress
- We will notify you when the vulnerability is fixed
- We will publicly disclose the vulnerability after a fix is released (with credit to you if desired)

## Security Considerations

### When Using FlowDriver

FlowDriver is a development and testing tool. Please be aware:

1. **API Keys and Credentials**: Do not commit API keys, tokens, or credentials to version control
2. **Network Security**: Be cautious when testing against production APIs
3. **SSL/TLS**: Always use SSL/TLS for sensitive data transmission
4. **Proto Files**: Validate gRPC proto files from untrusted sources before loading
5. **Local Storage**: Response data may be cached locally - be careful with sensitive information

### Build Security

- We use official dependencies from trusted sources
- Dependencies are pinned to specific versions
- Build process does not execute arbitrary code
- All dependencies are verified through package managers (Homebrew, apt)

## Security Features

FlowDriver implements the following security features:

- SSL/TLS support for encrypted connections
- Authentication methods (Basic, Bearer, API Key)
- Input validation for URLs and endpoints
- No automatic code execution from responses
- Isolated protocol handlers

## Known Security Limitations

- FlowDriver does not implement request signing (AWS SigV4, etc.)
- No built-in secrets management system
- Local storage is not encrypted
- No sandboxing of protocol handlers

## Security Updates

Security updates will be released as:
- Patch versions (0.9.x) for minor issues
- Minor versions (0.x.0) for significant security improvements

Subscribe to releases to stay informed about security updates.

## Acknowledgments

We appreciate the security research community and will acknowledge reporters who help us improve FlowDriver's security (unless you prefer to remain anonymous).

---

Last updated: 2025-01-01
