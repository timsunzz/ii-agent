#!/bin/bash

# II-Agent Setup Script
# This script helps you configure II-Agent for first-time use

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Print colored output
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_banner() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════════╗"
    echo "║ ██╗██╗       █████╗  ██████╗ ███████╗███╗   ██╗████████╗         ║"
    echo "║ ██║██║      ██╔══██╗██╔════╝ ██╔════╝████╗  ██║╚══██╔══╝         ║"
    echo "║ ██║██║█████╗███████║██║  ███╗█████╗  ██╔██╗ ██║   ██║            ║"
    echo "║ ██║██║╚════╝██╔══██║██║   ██║██╔══╝  ██║╚██╗██║   ██║            ║"
    echo "║ ██║██║      ██║  ██║╚██████╔╝███████╗██║ ╚████║   ██║            ║"
    echo "║ ╚═╝╚═╝      ╚═╝  ╚═╝ ╚═════╝ ╚══════╝╚═╝  ╚═══╝   ╚═╝            ║"
    echo "║                                                                  ║"
    echo "║                    🚀 Setup & Configuration                      ║"
    echo "╚══════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    echo ""
}

# Check if Docker is installed
check_docker() {
    print_info "Checking Docker installation..."
    if ! command -v docker &> /dev/null; then
        print_error "Docker is not installed. Please install Docker first."
        echo "Visit: https://docs.docker.com/get-docker/"
        exit 1
    fi
    
    if ! docker info &> /dev/null; then
        print_error "Docker daemon is not running. Please start Docker."
        exit 1
    fi
    
    print_success "Docker is installed and running"
}

# Check if Docker Compose is installed
check_docker_compose() {
    print_info "Checking Docker Compose installation..."
    if ! command -v docker compose &> /dev/null && ! command -v docker-compose &> /dev/null; then
        print_error "Docker Compose is not installed. Please install Docker Compose first."
        echo "Visit: https://docs.docker.com/compose/install/"
        exit 1
    fi
    print_success "Docker Compose is installed"
}

# Setup environment files
setup_env_files() {
    print_info "Setting up environment files..."
    
    # Root .env
    if [ ! -f ".env" ]; then
        print_info "Creating .env file from template..."
        cp .env.example .env
        print_success "Created .env file"
    else
        print_warning ".env file already exists, skipping..."
    fi
    
    # Frontend .env
    if [ ! -f "frontend/.env" ]; then
        print_info "Creating frontend/.env file from template..."
        cp frontend/.env.example frontend/.env
        print_success "Created frontend/.env file"
    else
        print_warning "frontend/.env file already exists, skipping..."
    fi
}

# Prompt for LLM API key
configure_llm() {
    echo ""
    echo -e "${BLUE}════════════════════════════════════════════════════════════════${NC}"
    echo -e "${BLUE}                  LLM API Configuration                         ${NC}"
    echo -e "${BLUE}════════════════════════════════════════════════════════════════${NC}"
    echo ""
    echo "You need at least ONE of the following API keys to use II-Agent:"
    echo ""
    echo "1. Anthropic (Claude models) - Recommended for best performance"
    echo "   Get key: https://console.anthropic.com/"
    echo ""
    echo "2. Google Gemini - Good balance of performance and cost"
    echo "   Get key: https://aistudio.google.com/app/apikey"
    echo ""
    echo "3. OpenAI - Fast and economical"
    echo "   Get key: https://platform.openai.com/api-keys"
    echo ""
    echo "4. Local Model (via LMStudio) - Free, runs on your machine"
    echo "   Download: https://lmstudio.ai/"
    echo ""
    
    read -p "Do you want to configure API keys now? (y/n): " configure_now
    
    if [[ "$configure_now" =~ ^[Yy]$ ]]; then
        # Anthropic
        read -p "Enter Anthropic API key (or press Enter to skip): " anthropic_key
        if [ ! -z "$anthropic_key" ]; then
            sed -i.bak "s|ANTHROPIC_API_KEY=.*|ANTHROPIC_API_KEY=$anthropic_key|g" .env
            print_success "Anthropic API key configured"
        fi
        
        # Google Gemini
        read -p "Enter Google Gemini API key (or press Enter to skip): " google_key
        if [ ! -z "$google_key" ]; then
            sed -i.bak "s|GOOGLE_API_KEY=.*|GOOGLE_API_KEY=$google_key|g" .env
            sed -i.bak "s|GOOGLE_API_KEY=.*|GOOGLE_API_KEY=$google_key|g" frontend/.env
            print_success "Google Gemini API key configured"
        fi
        
        # OpenAI
        read -p "Enter OpenAI API key (or press Enter to skip): " openai_key
        if [ ! -z "$openai_key" ]; then
            sed -i.bak "s|OPENAI_API_KEY=.*|OPENAI_API_KEY=$openai_key|g" .env
            print_success "OpenAI API key configured"
        fi
        
        # Clean up backup files
        rm -f .env.bak frontend/.env.bak
    else
        print_warning "Skipping API key configuration. You can edit .env file manually later."
    fi
}

# Optional: Configure Google Drive
configure_google_drive() {
    echo ""
    echo -e "${BLUE}════════════════════════════════════════════════════════════════${NC}"
    echo -e "${BLUE}            Google Drive Integration (Optional)                 ${NC}"
    echo -e "${BLUE}════════════════════════════════════════════════════════════════${NC}"
    echo ""
    read -p "Do you want to configure Google Drive integration? (y/n): " configure_drive
    
    if [[ "$configure_drive" =~ ^[Yy]$ ]]; then
        echo "To enable Google Drive:"
        echo "1. Go to https://console.cloud.google.com/apis/credentials"
        echo "2. Create OAuth 2.0 credentials"
        echo "3. Enable Google Drive API and Google Picker API"
        echo ""
        
        read -p "Enter Google Client ID: " client_id
        read -p "Enter Google Client Secret: " client_secret
        
        if [ ! -z "$client_id" ] && [ ! -z "$client_secret" ]; then
            sed -i.bak "s|GOOGLE_CLIENT_ID=.*|GOOGLE_CLIENT_ID=$client_id|g" frontend/.env
            sed -i.bak "s|GOOGLE_CLIENT_SECRET=.*|GOOGLE_CLIENT_SECRET=$client_secret|g" frontend/.env
            rm -f frontend/.env.bak
            print_success "Google Drive integration configured"
        fi
    else
        print_info "Skipping Google Drive integration"
    fi
}

# Create workspace directory
create_workspace() {
    print_info "Creating workspace directory..."
    mkdir -p ~/.ii_agent/workspace
    print_success "Workspace directory created at ~/.ii_agent/workspace"
}

# Check port availability
check_ports() {
    print_info "Checking port availability..."
    
    PORTS=(3000 8000 8080 9000 17300)
    PORT_NAMES=("Frontend" "Backend" "Nginx" "Code Server" "Sandbox")
    
    for i in "${!PORTS[@]}"; do
        PORT=${PORTS[$i]}
        NAME=${PORT_NAMES[$i]}
        
        if lsof -Pi :$PORT -sTCP:LISTEN -t >/dev/null 2>&1 ; then
            print_warning "Port $PORT ($NAME) is already in use"
            read -p "Continue anyway? (y/n): " continue_anyway
            if [[ ! "$continue_anyway" =~ ^[Yy]$ ]]; then
                print_error "Setup cancelled. Please free port $PORT and try again."
                exit 1
            fi
        fi
    done
    
    print_success "Port check completed"
}

# Final instructions
print_final_instructions() {
    echo ""
    echo -e "${GREEN}════════════════════════════════════════════════════════════════${NC}"
    echo -e "${GREEN}              🎉 Setup Complete! 🎉                             ${NC}"
    echo -e "${GREEN}════════════════════════════════════════════════════════════════${NC}"
    echo ""
    echo "Next steps:"
    echo ""
    echo "1. Review your configuration:"
    echo -e "   ${BLUE}cat .env${NC}"
    echo ""
    echo "2. Start II-Agent:"
    echo -e "   ${BLUE}./start.sh${NC}"
    echo ""
    echo "3. Access the web interface:"
    echo -e "   ${BLUE}http://localhost:3000${NC}"
    echo ""
    echo "4. (Optional) Stop II-Agent:"
    echo -e "   ${BLUE}./stop.sh${NC}"
    echo ""
    echo "For more information:"
    echo "  - English: README.md"
    echo "  - 中文: README_CN.md"
    echo "  - Improvements: IMPROVEMENTS.md"
    echo ""
    echo -e "${YELLOW}Need help? Join our Discord: https://discord.gg/yDWPsshPHB${NC}"
    echo ""
}

# Main setup flow
main() {
    print_banner
    
    check_docker
    check_docker_compose
    setup_env_files
    configure_llm
    configure_google_drive
    create_workspace
    check_ports
    
    print_final_instructions
}

main
