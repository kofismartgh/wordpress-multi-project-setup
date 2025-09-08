#!/bin/bash

# Enhanced Dynamic User Data Script for WordPress Installation on AWS
# Supports both single project and multiple projects with robust validation

# Global variables
LOG_FILE="/var/log/wordpress_dynamic_install.log"
PROJECTS=()
OS_ID=""
OS_LIKE=""
APACHE_CONF_DIR=""
APACHE_USER=""
APACHE_GROUP=""

# Function to validate project name
validate_project_name() {
    local name="$1"
    
    # Check if name is empty
    if [ -z "$name" ]; then
        echo "Error: Project name cannot be empty"
        return 1
    fi
    
    # Check length (max 50 characters for practical purposes)
    if [ ${#name} -gt 50 ]; then
        echo "Error: Project name too long (${#name} > 50 characters): $name"
        return 1
    fi
    
    # Check minimum length
    if [ ${#name} -lt 2 ]; then
        echo "Error: Project name too short (minimum 2 characters): $name"
        return 1
    fi
    
    # Check for valid characters (alphanumeric, hyphens, underscores only)
    if [[ ! "$name" =~ ^[a-zA-Z0-9_-]+$ ]]; then
        echo "Error: Project name contains invalid characters: $name (only letters, numbers, hyphens, and underscores allowed)"
        return 1
    fi
    
    # Check if name starts or ends with hyphen or underscore
    if [[ "$name" =~ ^[-_] ]] || [[ "$name" =~ [-_]$ ]]; then
        echo "Error: Project name cannot start or end with hyphen or underscore: $name"
        return 1
    fi
    
    # Check for consecutive special characters
    if [[ "$name" =~ [-_]{2,} ]]; then
        echo "Error: Project name cannot contain consecutive hyphens or underscores: $name"
        return 1
    fi
    
    return 0
}

# Enhanced domain validation function
validate_domain() {
    local domain="$1"
    
    # Check if domain is empty
    if [ -z "$domain" ]; then
        echo "Error: Domain cannot be empty"
        return 1
    fi
    
    # Check total length (max 253 characters for FQDN)
    if [ ${#domain} -gt 253 ]; then
        echo "Error: Domain too long (${#domain} > 253 characters): $domain"
        return 1
    fi
    
    # Check if it contains at least one dot
    if [[ ! "$domain" =~ \. ]]; then
        echo "Error: Domain must contain a TLD (e.g., .com): $domain"
        return 1
    fi
    
    # Split domain into parts
    IFS='.' read -ra DOMAIN_PARTS <<< "$domain"
    
    # Check if we have at least 2 parts
    if [ ${#DOMAIN_PARTS[@]} -lt 2 ]; then
        echo "Error: Domain must have at least domain.tld format: $domain"
        return 1
    fi
    
    # Validate each part
    for i in "${!DOMAIN_PARTS[@]}"; do
        local part="${DOMAIN_PARTS[$i]}"
        
        # Check if part is empty
        if [ -z "$part" ]; then
            echo "Error: Empty part in domain: $domain"
            return 1
        fi
        
        # Check part length (max 63 characters per label)
        if [ ${#part} -gt 63 ]; then
            echo "Error: Domain part too long (${#part} > 63): '$part' in $domain"
            return 1
        fi
        
        # Check if part starts or ends with hyphen
        if [[ "$part" =~ ^- ]] || [[ "$part" =~ -$ ]]; then
            echo "Error: Domain part cannot start or end with hyphen: '$part' in $domain"
            return 1
        fi
        
        # Check for valid characters (letters, numbers, hyphens only)
        if [[ ! "$part" =~ ^[a-zA-Z0-9-]+$ ]]; then
            echo "Error: Invalid characters in domain part: '$part' in $domain (only letters, numbers, and hyphens allowed)"
            return 1
        fi
    done
    
    # Check TLD (last part) - must be at least 2 characters and only letters
    local tld="${DOMAIN_PARTS[-1]}"
    if [ ${#tld} -lt 2 ]; then
        echo "Error: TLD too short (minimum 2 characters): '$tld' in $domain"
        return 1
    fi
    
    if [[ ! "$tld" =~ ^[a-zA-Z]+$ ]]; then
        echo "Error: TLD must contain only letters: '$tld' in $domain"
        return 1
    fi
    
    # Additional check: ensure no consecutive dots
    if [[ "$domain" =~ \.\. ]]; then
        echo "Error: Domain cannot contain consecutive dots: $domain"
        return 1
    fi
    
    return 0
}

# Function to display usage information
show_usage() {
    echo "Usage: $0 [OPTIONS] [PROJECTS...]"
    echo ""
    echo "Single project mode:"
    echo "  $0 project_name project_domain"
    echo ""
    echo "Multiple projects mode:"
    echo "  $0 project1 domain1 project2 domain2 project3 domain3"
    echo "  $0 --json projects.json"
    echo "  $0 --file projects.txt"
    echo ""
    echo "JSON format (projects.json):"
    echo '  [{"name": "project1", "domain": "domain1.com"}, {"name": "project2", "domain": "domain2.com"}]'
    echo ""
    echo "Text file format (projects.txt):"
    echo "  project1 domain1.com"
    echo "  project2 domain2.com"
    echo "  project3 domain3.com"
    echo ""
    echo "Validation Rules:"
    echo "  Project names: 2-50 chars, alphanumeric + hyphens/underscores, no consecutive special chars"
    echo "  Domains: RFC compliant, max 253 chars, valid TLD, no consecutive dots"
    echo ""
    echo "Options:"
    echo "  --json FILE    Load projects from JSON file"
    echo "  --file FILE    Load projects from text file"
    echo "  --help         Show this help message"
    echo "  --validate     Validate input without installation (dry run)"
}

# Function to parse command line arguments
parse_arguments() {
    local args=("$@")
    local i=0
    local validate_only=false
    
    while [ $i -lt ${#args[@]} ]; do
        case "${args[$i]}" in
            --help|-h)
                show_usage
                exit 0
                ;;
            --validate)
                validate_only=true
                i=$((i+1))
                ;;
            --json)
                if [ $((i+1)) -lt ${#args[@]} ]; then
                    load_projects_from_json "${args[$((i+1))]}"
                    i=$((i+2))
                else
                    echo "Error: --json requires a filename"
                    exit 1
                fi
                ;;
            --file)
                if [ $((i+1)) -lt ${#args[@]} ]; then
                    load_projects_from_file "${args[$((i+1))]}"
                    i=$((i+2))
                else
                    echo "Error: --file requires a filename"
                    exit 1
                fi
                ;;
            *)
                # Treat as project name and domain pair
                if [ $((i+1)) -lt ${#args[@]} ]; then
                    local project_name="${args[$i]}"
                    local project_domain="${args[$((i+1))]}"
                    
                    # Validate inputs
                    if ! validate_project_name "$project_name"; then
                        exit 1
                    fi
                    
                    if ! validate_domain "$project_domain"; then
                        exit 1
                    fi
                    
                    PROJECTS+=("$project_name:$project_domain")
                    i=$((i+2))
                else
                    echo "Error: Odd number of arguments. Each project needs both name and domain."
                    exit 1
                fi
                ;;
        esac
    done
    
    # If validate-only mode, show validation results and exit
    if [ "$validate_only" = true ]; then
        echo "Validation completed successfully for all projects:"
        for project in "${PROJECTS[@]}"; do
            local project_name="${project%%:*}"
            local project_domain="${project##*:}"
            echo "  ✓ $project_name -> $project_domain"
        done
        exit 0
    fi
}

# Function to load projects from JSON file
load_projects_from_json() {
    local json_file="$1"
    
    if [ ! -f "$json_file" ]; then
        echo "Error: JSON file '$json_file' not found"
        exit 1
    fi
    
    # Check if jq is available
    if ! command -v jq &> /dev/null; then
        echo "Error: jq is required for JSON parsing. Please install jq first."
        exit 1
    fi
    
    # Parse JSON and extract project name:domain pairs
    while IFS= read -r line; do
        local name=$(echo "$line" | jq -r '.name')
        local domain=$(echo "$line" | jq -r '.domain')
        if [ "$name" != "null" ] && [ "$domain" != "null" ]; then
            # Validate inputs
            if ! validate_project_name "$name"; then
                echo "Error in JSON file '$json_file' for project '$name'"
                exit 1
            fi
            
            if ! validate_domain "$domain"; then
                echo "Error in JSON file '$json_file' for domain '$domain'"
                exit 1
            fi
            
            PROJECTS+=("$name:$domain")
        fi
    done < <(jq -c '.[]' "$json_file")
}

# Function to load projects from text file
load_projects_from_file() {
    local file="$1"
    
    if [ ! -f "$file" ]; then
        echo "Error: File '$file' not found"
        exit 1
    fi
    
    local line_number=0
    while IFS= read -r line; do
        line_number=$((line_number + 1))
        
        # Skip empty lines and comments
        if [ -n "$line" ] && [[ ! "$line" =~ ^[[:space:]]*# ]]; then
            local name=$(echo "$line" | awk '{print $1}')
            local domain=$(echo "$line" | awk '{print $2}')
            if [ -n "$name" ] && [ -n "$domain" ]; then
                # Validate inputs
                if ! validate_project_name "$name"; then
                    echo "Error in file '$file' line $line_number for project '$name'"
                    exit 1
                fi
                
                if ! validate_domain "$domain"; then
                    echo "Error in file '$file' line $line_number for domain '$domain'"
                    exit 1
                fi
                
                PROJECTS+=("$name:$domain")
            else
                echo "Warning: Skipping invalid line $line_number in '$file': $line"
            fi
        fi
    done < "$file"
}

# Function to setup a single project
setup_project() {
    local project_name="$1"
    local project_domain="$2"
    local project_log="/var/log/wordpress_${project_name}_install.log"
    
    echo "=========================================="
    echo "Setting up project: $project_name"
    echo "Domain: $project_domain"
    echo "=========================================="
    
    # Log project-specific operations to separate file
    exec 3> >(tee -a "$project_log")
    exec 4>&1
    exec 1>&3
    exec 2>&3
    
    # --- WordPress Download and Setup (Common for all OS) ---
    echo "Downloading and extracting WordPress for $project_name..."
    cd /var/www/html
    sudo wget https://wordpress.org/latest.tar.gz
    if [ $? -ne 0 ]; then
        echo "Error: Failed to download WordPress for $project_name."
        return 1
    fi
    sudo tar -xzf latest.tar.gz
    if [ $? -ne 0 ]; then
        echo "Error: Failed to extract WordPress for $project_name."
        return 1
    fi

    # Setup WordPress directory
    echo "Setting up WordPress directory for $project_name..."
    sudo mkdir -p /var/www/html/"$project_name"
    sudo cp -r wordpress/* /var/www/html/"$project_name"/
    if [ $? -ne 0 ]; then
        echo "Error: Failed to copy WordPress files for $project_name."
        return 1
    fi

    # Set appropriate permissions for WordPress files
    echo "Setting permissions for WordPress files for $project_name..."
    sudo chown -R "$APACHE_USER":"$APACHE_GROUP" /var/www/html/"$project_name"
    sudo chmod -R 775 /var/www/html/"$project_name"

    # --- Apache Virtual Host Configuration ---
    echo "Configuring Apache Virtual Host for $project_name..."
    VHOST_CONF="${APACHE_CONF_DIR}/${project_domain}.conf"

    if [[ "$OS_ID" == "ubuntu" ]]; then
        sudo bash -c "cat > \"$VHOST_CONF\" <<EOF
<VirtualHost *:80>
    ServerName ${project_domain}
    ServerAlias www.${project_domain}
    DocumentRoot /var/www/html/${project_name}
    ErrorLog \${APACHE_LOG_DIR}/${project_name}-error.log
    CustomLog \${APACHE_LOG_DIR}/${project_name}-access.log combined

    <Directory /var/www/html/${project_name}>
        Options Indexes FollowSymLinks
        AllowOverride All
        Require all granted
    </Directory>
</VirtualHost>
EOF"

        if [ $? -ne 0 ]; then
            echo "Error: Failed to create virtual host configuration for $project_name on Ubuntu."
            return 1
        fi

        # Enable the new virtual host
        echo "Enabling the new virtual host for $project_name..."
        sudo a2ensite ${project_domain}.conf
        if [ $? -ne 0 ]; then
            echo "Error: Failed to enable virtual host for $project_name on Ubuntu."
            return 1
        fi

    else # Amazon Linux and CentOS/RHEL
        sudo bash -c "cat > \"$VHOST_CONF\" <<EOF
<VirtualHost *:80>
    ServerName ${project_domain}
    ServerAlias ${project_domain}
    ServerAdmin webmaster@localhost
    DocumentRoot /var/www/html/${project_name}
    ErrorLog /var/log/httpd/${project_name}-error.log
    CustomLog /var/log/httpd/${project_name}-access.log combined
</VirtualHost>
EOF"

        if [ $? -ne 0 ]; then
            echo "Error: Failed to create virtual host configuration for $project_name on Amazon Linux/CentOS/RHEL."
            return 1
        fi
    fi
    
    # Restore stdout and stderr
    exec 1>&4
    exec 2>&4
    exec 3>&-
    
    echo "Project $project_name setup completed successfully!"
    return 0
}

# Function to setup system dependencies (run once for all projects)
setup_system_dependencies() {
    echo "Setting up system dependencies..."
    
    # --- OS Detection ---
    OS_ID="$(grep ^ID= /etc/os-release | cut -d= -f2 | tr -d '"')"
    OS_LIKE="$(grep ^ID_LIKE= /etc/os-release | cut -d= -f2 | tr -d '"')"

    echo "Detected OS_ID: $OS_ID"
    echo "Detected OS_LIKE: $OS_LIKE"

    # --- OS-Specific Installation and Configuration ---
    if [[ "$OS_ID" == "amzn" ]]; then
        echo "Detected Amazon Linux. Running Amazon Linux specific installation..."

        # Update system packages
        echo "Updating system packages..."
        sudo dnf update -y

        # Install Apache, PHP, and related modules
        echo "Installing Apache, PHP, and related modules..."
        sudo dnf install -y httpd wget php-fpm php-mysqli php-json php php-devel
        if [ $? -ne 0 ]; then
            echo "Error: Failed to install Apache, PHP, and related modules on Amazon Linux."
            return 1
        fi

        # Start and enable Apache
        echo "Starting and enabling Apache..."
        sudo systemctl start httpd
        sudo systemctl enable httpd
        if [ $? -ne 0 ]; then
            echo "Error: Failed to start/enable Apache on Amazon Linux."
            return 1
        fi

        # Install mod_ssl
        echo "Installing mod_ssl..."
        sudo dnf install -y mod_ssl
        if [ $? -ne 0 ]; then
            echo "Error: Failed to install mod_ssl on Amazon Linux."
            return 1
        fi

        # Restart Apache after mod_ssl installation
        echo "Restarting Apache..."
        sudo systemctl restart httpd
        if [ $? -ne 0 ]; then
            echo "Error: Failed to restart Apache after mod_ssl on Amazon Linux."
            return 1
        fi

        # Install MariaDB client
        echo "Installing MariaDB client..."
        sudo dnf install -y mariadb105
        if [ $? -ne 0 ]; then
            echo "Error: Failed to install MariaDB client on Amazon Linux."
            return 1
        fi

        APACHE_CONF_DIR="/etc/httpd/conf.d"
        APACHE_USER="www-data"
        APACHE_GROUP="www-data"

    elif [[ "$OS_ID" == "ubuntu" ]]; then
        echo "Detected Ubuntu. Running Ubuntu specific installation..."

        # Update system packages
        echo "Updating system packages..."
        sudo apt update -y

        # Install Apache, PHP, and related modules
        echo "Installing Apache, PHP, and related modules..."
        sudo apt install -y apache2 wget php libapache2-mod-php php-mysql php-json php-cli php-dev
        if [ $? -ne 0 ]; then
            echo "Error: Failed to install Apache, PHP, and related modules on Ubuntu."
            return 1
        fi

        # Enable Apache modules
        echo "Enabling Apache modules..."
        sudo a2enmod php
        sudo a2enmod rewrite

        # Start and enable Apache
        echo "Starting and enabling Apache..."
        sudo systemctl start apache2
        sudo systemctl enable apache2
        if [ $? -ne 0 ]; then
            echo "Error: Failed to start/enable Apache on Ubuntu."
            return 1
        fi

        # Install MariaDB client
        echo "Installing MariaDB client..."
        sudo apt install -y mariadb-client
        if [ $? -ne 0 ]; then
            echo "Error: Failed to install MariaDB client on Ubuntu."
            return 1
        fi

        APACHE_CONF_DIR="/etc/apache2/sites-available"
        APACHE_USER="www-data"
        APACHE_GROUP="www-data"

    elif [[ "$OS_ID" == "centos" || "$OS_LIKE" == *"rhel"* ]]; then
        echo "Detected CentOS/RHEL. Running CentOS/RHEL specific installation..."

        # Update system packages
        echo "Updating system packages..."
        sudo dnf update -y

        # Install Apache, PHP, and related modules
        echo "Installing Apache, PHP, and related modules..."
        sudo dnf install -y httpd wget php-fpm php-mysqli php-json php php-devel
        if [ $? -ne 0 ]; then
            echo "Error: Failed to install Apache, PHP, and related modules on CentOS/RHEL."
            return 1
        fi

        # Start and enable Apache
        echo "Starting and enabling Apache..."
        sudo systemctl start httpd
        sudo systemctl enable httpd
        if [ $? -ne 0 ]; then
            echo "Error: Failed to start/enable Apache on CentOS/RHEL."
            return 1
        fi

        # Install mod_ssl
        echo "Installing mod_ssl..."
        sudo dnf install -y mod_ssl
        if [ $? -ne 0 ]; then
            echo "Error: Failed to install mod_ssl on CentOS/RHEL."
            return 1
        fi

        # Restart Apache after mod_ssl installation
        echo "Restarting Apache..."
        sudo systemctl restart httpd
        if [ $? -ne 0 ]; then
            echo "Error: Failed to restart Apache after mod_ssl on CentOS/RHEL."
            return 1
        fi

        # Install MariaDB client
        echo "Installing MariaDB client..."
        sudo dnf install -y mariadb
        if [ $? -ne 0 ]; then
            echo "Error: Failed to install MariaDB client on CentOS/RHEL."
            return 1
        fi

        APACHE_CONF_DIR="/etc/httpd/conf.d"
        APACHE_USER="apache"
        APACHE_GROUP="apache"

    else
        echo "Error: Unsupported operating system detected. OS_ID: $OS_ID, OS_LIKE: $OS_LIKE"
        return 1
    fi
    
    return 0
}

# Function to restart Apache after all projects are configured
restart_apache() {
    echo "Restarting Apache to apply all virtual host changes..."
    
    if [[ "$OS_ID" == "ubuntu" ]]; then
        # Disable default Apache virtual host
        echo "Disabling default Apache virtual host..."
        sudo a2dissite 000-default.conf
        
        sudo systemctl restart apache2
        if [ $? -ne 0 ]; then
            echo "Error: Failed to restart Apache after vhost config on Ubuntu."
            return 1
        fi
    else
        sudo systemctl restart httpd
        if [ $? -ne 0 ]; then
            echo "Error: Failed to restart Apache after vhost config on Amazon Linux/CentOS/RHEL."
            return 1
        fi
    fi
    
    return 0
}

# Main execution
main() {
    # Parse command line arguments
    parse_arguments "$@"
    
    # Check if projects were loaded
    if [ ${#PROJECTS[@]} -eq 0 ]; then
        echo "Error: No projects specified. Use --help for usage information."
        exit 1
    fi
    
    # Setup logging
    exec > >(tee -a $LOG_FILE) 2>&1
    
    echo "Starting enhanced WordPress installation script..."
    echo "Number of projects to setup: ${#PROJECTS[@]}"
    
    # Setup system dependencies once
    if ! setup_system_dependencies; then
        echo "Error: Failed to setup system dependencies."
        exit 1
    fi
    
    # Process each project
    local failed_projects=()
    local successful_projects=()
    
    for project in "${PROJECTS[@]}"; do
        local project_name="${project%%:*}"
        local project_domain="${project##*:}"
        
        if setup_project "$project_name" "$project_domain"; then
            successful_projects+=("$project_name")
        else
            failed_projects+=("$project_name")
            echo "Warning: Failed to setup project $project_name"
        fi
    done
    
    # Restart Apache after all projects are configured
    if ! restart_apache; then
        echo "Error: Failed to restart Apache."
        exit 1
    fi
    
    # Summary
    echo ""
    echo "=========================================="
    echo "Installation Summary:"
    echo "=========================================="
    echo "Successful projects: ${#successful_projects[@]}"
    for project in "${successful_projects[@]}"; do
        echo "  ✓ $project"
    done
    
    if [ ${#failed_projects[@]} -gt 0 ]; then
        echo "Failed projects: ${#failed_projects[@]}"
        for project in "${failed_projects[@]}"; do
            echo "  ✗ $project"
        done
        echo ""
        echo "Check individual project logs in /var/log/wordpress_*_install.log"
        exit 1
    else
        echo "All projects installed successfully!"
    fi
}

# Run main function with all arguments
main "$@"
