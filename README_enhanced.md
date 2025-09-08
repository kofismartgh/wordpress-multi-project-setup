# Enhanced WordPress Multi-Project Installation Script

This is an enhanced version of the WordPress installation script with robust input validation, security improvements, and additional features.

## 🚀 New Features

### ✅ **Robust Input Validation**
- **Project Name Validation**: 2-50 characters, alphanumeric + hyphens/underscores, no consecutive special characters
- **Domain Validation**: RFC-compliant domain validation supporting complex domains like `api.payment.com.gh`
- **Real-time Validation**: Inputs are validated before any installation begins
- **Detailed Error Messages**: Clear, specific error messages for validation failures

### ✅ **Enhanced Security**
- Input sanitization and validation
- Secure file permissions
- Protection against malicious input

### ✅ **New Options**
- `--validate`: Dry run mode - validates inputs without installation
- Enhanced help with validation rules
- Better error reporting

## 📋 Usage Examples

### Single Project (with validation)
```bash
./dynamice_enhanced.sh my-blog myblog.example.com
```

### Multiple Projects - Command Line
```bash
./dynamice_enhanced.sh payment-api api.payment.com.gh personnel-system personnel-ns.gov-jh.com
```

### Multiple Projects - JSON File
```bash
./dynamice_enhanced.sh --json projects_enhanced.json
```

### Multiple Projects - Text File
```bash
./dynamice_enhanced.sh --file projects_enhanced.txt
```

### Validation Only (Dry Run)
```bash
./dynamice_enhanced.sh --validate payment-api api.payment.com.gh
```

### Help
```bash
./dynamice_enhanced.sh --help
```

## 🔍 Validation Rules

### Project Name Validation
- **Length**: 2-50 characters
- **Characters**: Letters, numbers, hyphens (-), underscores (_)
- **Restrictions**: 
  - Cannot start or end with hyphen or underscore
  - Cannot contain consecutive special characters
  - Must be unique per installation

### Domain Validation
- **Length**: Maximum 253 characters total
- **Format**: Must contain at least one dot (domain.tld)
- **Labels**: Maximum 63 characters per label
- **Characters**: Letters, numbers, hyphens (in labels only)
- **TLD**: Must be at least 2 characters, letters only
- **Restrictions**:
  - No consecutive dots
  - Labels cannot start or end with hyphens
  - No empty labels

## ✅ Valid Examples

### Project Names
```
my-blog          ✅ Valid
blog_2024        ✅ Valid
api-v2           ✅ Valid
test123          ✅ Valid
```

### Domains
```
api.payment.com.gh                    ✅ Valid
personnel-ns.gov-jh.com               ✅ Valid
staging.api.payment.com.gh            ✅ Valid
test-api.example.org                  ✅ Valid
subdomain.example.com                 ✅ Valid
very-long-subdomain.example.com       ✅ Valid
```

## ❌ Invalid Examples

### Project Names
```
-my-blog         ❌ Starts with hyphen
blog--test       ❌ Consecutive hyphens
my_blog_         ❌ Ends with underscore
a                ❌ Too short (1 char)
very-long-project-name-that-exceeds-fifty-characters-limit  ❌ Too long
my@blog          ❌ Invalid character (@)
```

### Domains
```
domain..com      ❌ Consecutive dots
-domain.com      ❌ Label starts with hyphen
domain-.com      ❌ Label ends with hyphen
domain           ❌ No TLD
domain.c         ❌ TLD too short
domain.123       ❌ TLD contains numbers
```

## 📁 Configuration Files

### JSON Format (projects_enhanced.json)
```json
[
  {
    "name": "payment-api",
    "domain": "api.payment.com.gh"
  },
  {
    "name": "personnel-system", 
    "domain": "personnel-ns.gov-jh.com"
  }
]
```

### Text Format (projects_enhanced.txt)
```
# Enhanced WordPress Projects Configuration File
# Format: project_name domain.com

payment-api api.payment.com.gh
personnel-system personnel-ns.gov-jh.com
blog-main blog.example.com
```

## 🔧 Error Handling

The enhanced script provides detailed error messages:

```bash
# Example validation errors
Error: Project name contains invalid characters: my@blog (only letters, numbers, hyphens, and underscores allowed)
Error: Domain part cannot start or end with hyphen: '-domain' in -domain.com
Error: TLD too short (minimum 2 characters): 'c' in domain.c
```

## 🚀 Advanced Features

### Dry Run Mode
Test your configuration without installing:
```bash
./dynamice_enhanced.sh --validate --json projects_enhanced.json
```

### Enhanced Logging
- Main log: `/var/log/wordpress_dynamic_install.log`
- Per-project logs: `/var/log/wordpress_{project_name}_install.log`
- Validation errors are logged with timestamps

### Backward Compatibility
The enhanced script maintains full compatibility with the original script:
```bash
# Original usage still works
./dynamice_enhanced.sh project_name project_domain
```

## 🛡️ Security Improvements

1. **Input Sanitization**: All inputs are validated before processing
2. **Path Traversal Protection**: Project names cannot contain path traversal characters
3. **Length Limits**: Prevents buffer overflow attacks
4. **Character Restrictions**: Only allows safe characters for file system operations

## 📊 Performance

- **Validation Speed**: Fast regex-based validation
- **Memory Efficient**: Validates inputs without loading large files
- **Early Exit**: Stops on first validation error to save time

## 🔄 Migration from Original Script

To migrate from the original script:

1. **Copy your existing configuration files**
2. **Run validation first**: `./dynamice_enhanced.sh --validate --file your_projects.txt`
3. **Fix any validation errors**
4. **Run the installation**: `./dynamice_enhanced.sh --file your_projects.txt`

## 📝 Requirements

- `jq` command-line JSON processor (for JSON file support)
- Root/sudo access for system package installation
- Internet connection for WordPress download
- Bash 4.0+ (for associative arrays and advanced features)

## 🆚 Comparison with Original Script

| Feature | Original | Enhanced |
|---------|----------|----------|
| Multi-project support | ✅ | ✅ |
| Input validation | ❌ | ✅ |
| Security checks | ❌ | ✅ |
| Dry run mode | ❌ | ✅ |
| Complex domain support | ⚠️ | ✅ |
| Detailed error messages | ❌ | ✅ |
| Backward compatibility | N/A | ✅ |

The enhanced script is a drop-in replacement with significant improvements in security, validation, and user experience.
