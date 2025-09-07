# WordPress Multi-Project Installation Script

I built this script out of a real need: I often had to set up multiple WordPress projects, and repeating the same installation steps over and over on the same server quickly became time-consuming. To solve that, I enhanced my template installer so it can now configure multiple WordPress sites in a single run, while still supporting the original single-project mode.

This script is designed to work on one instance at a time (not distributed across multiple servers) and has been tested on:

Amazon Linux

Ubuntu 24.04

CentOS 9

👉 Recommended usage: use the JSON input method (--json) for clarity and maintainability, especially when handling several projects.

## Features

- **Single Project Mode**: Maintains backward compatibility with the original script
- **Multiple Project Mode**: Supports various input formats for multiple projects
- **Error Handling**: Individual project failures don't stop the entire process
- **Detailed Logging**: Separate logs for each project and overall process
- **Flexible Input**: Command line arguments, JSON files, or text files

## Usage

### Single Project (Original Mode)
```bash
./dynamice.sh project_name project_domain
```

### Multiple Projects - Command Line
```bash
./dynamice.sh project1 domain1.com project2 domain2.com project3 domain3.com
```

### Multiple Projects - JSON File
```bash
./dynamice.sh --json projects.json
```

### Multiple Projects - Text File
```bash
./dynamice.sh --file projects.txt
```

### Help
```bash
./dynamice.sh --help
```

## Input Formats

### JSON Format (projects.json)
```json
[
  {
    "name": "blog1",
    "domain": "blog1.solotest.win"
  },
  {
    "name": "portfolio", 
    "domain": "portfolio.solotest.win"
  }
]
```

### Text File Format (projects.txt)
```
# WordPress Projects Configuration File
# Format: project_name domain.com

blog1 blog1.solotest.win
portfolio portfolio.solotest.win
ecommerce shop.solotest.win
```

## What the Script Does

For each project, the script:

1. **System Setup** (done once for all projects):
   - Detects the operating system (Amazon Linux, Ubuntu, CentOS/RHEL)
   - Updates system packages
   - Installs Apache, PHP, and MariaDB client
   - Configures Apache modules and services

2. **Per-Project Setup**:
   - Downloads and extracts WordPress
   - Creates project-specific directory structure
   - Sets appropriate file permissions
   - Configures Apache virtual host
   - Enables the virtual host (Ubuntu only)

3. **Final Steps**:
   - Restarts Apache to apply all virtual host configurations
   - Provides installation summary

## Logging

- **Main Log**: `/var/log/wordpress_dynamic_install.log`
- **Per-Project Logs**: `/var/log/wordpress_{project_name}_install.log`

## Error Handling

- If system setup fails, the script exits immediately
- If individual project setup fails, it continues with remaining projects
- Failed projects are reported in the final summary
- Individual project logs help with troubleshooting

## Requirements

- `jq` command-line JSON processor (for JSON file support)
- Root/sudo access for system package installation
- Internet connection for WordPress download

## Examples

### Example 1: Single Project
```bash
./dynamice.sh myblog myblog.solotest.win
```

### Example 2: Multiple Projects via Command Line
```bash
./dynamice.sh blog1 blog1.solotest.win portfolio portfolio.solotest.win shop shop.solotest.win
```

### Example 3: Multiple Projects via JSON
```bash
./dynamice.sh --json projects.json
```

### Example 4: Multiple Projects via Text File
```bash
./dynamice.sh --file projects.txt
```

## Backward Compatibility

The script maintains full backward compatibility with the original single-project usage:
```bash
./dynamice.sh project_name project_domain
```

This will work exactly as before, with the same functionality and behavior.
