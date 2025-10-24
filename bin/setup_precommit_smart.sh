#!/bin/bash
# Pre-commit Hook智能部署脚本 (UV集成版本)
# 基于setup_precommit.sh，添加UV支持以提升10-100倍安装速度
#
# ADR-006: UV集成支持
# ADR-007: UV环境自适应部署策略

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m'

# 全局变量
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CONFIG_DIR="$PROJECT_ROOT/config"
TOOLS_DIR="$SCRIPT_DIR/tools"
TARGET_DIR=""
FORCE_OVERWRITE=false
SKIP_INSTALL=false
DRY_RUN=false
USE_UV=false
UV_AVAILABLE=false
BACKUP_FILE=""

# 错误处理函数
handle_deployment_error() {
    local exit_code=$?
    echo -e "\n${RED}❌ 部署过程发生错误！${NC}"

    # 如果有备份文件，执行自动回滚
    if [[ -n "$BACKUP_FILE" && -f "$BACKUP_FILE" ]]; then
        echo -e "${YELLOW}🔄 检测到备份文件，开始自动回滚...${NC}"
        if restore_backup_config "$BACKUP_FILE"; then
            echo -e "${GREEN}✅ 配置已自动回滚到部署前状态${NC}"
        else
            echo -e "${RED}❌ 自动回滚失败，请手动恢复${NC}"
            echo -e "${BLUE}💡 备份文件位置: $BACKUP_FILE${NC}"
        fi
    fi

    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${YELLOW}部署失败。请检查错误信息并重试。${NC}"
    exit $exit_code
}

# 显示帮助信息
show_help() {
    cat << EOF
Pre-commit Hook智能部署工具 (UV集成版本)

用法: $0 [选项] [目标目录]

选项:
    -h, --help          显示此帮助信息
    -d, --dry-run       零风险部署验证（不修改任何文件）
    -f, --force         强制覆盖现有配置文件
    -s, --skip-install  跳过pre-commit工具安装
    --use-uv            强制使用UV进行安装（如果可用）
    --no-uv             禁用UV，使用传统pip安装

示例:
    $0                       # 在当前目录智能部署
    $0 /path/to/project      # 在指定目录部署
    $0 --dry-run ./project   # 验证部署兼容性
    $0 --use-uv ./project    # 优先使用UV安装
    $0 --no-uv ./project     # 强制使用传统pip

说明:
    此工具会将当前仓库的pre-commit配置复制到目标项目。
    支持UV包管理器，提供10-100倍的安装速度提升。
    自动检测项目环境，智能选择最佳部署方式。

EOF
}

# 解析命令行参数
parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                exit 0
                ;;
            -d|--dry-run)
                DRY_RUN=true
                shift
                ;;
            -f|--force)
                FORCE_OVERWRITE=true
                shift
                ;;
            -s|--skip-install)
                SKIP_INSTALL=true
                shift
                ;;
            --use-uv)
                USE_UV=true
                shift
                ;;
            --no-uv)
                USE_UV=false
                shift
                ;;
            -*)
                echo -e "${RED}❌ 未知选项: $1${NC}"
                show_help
                exit 1
                ;;
            *)
                if [[ -z "$TARGET_DIR" ]]; then
                    TARGET_DIR="$1"
                else
                    echo -e "${RED}❌ 多余的参数: $1${NC}"
                    show_help
                    exit 1
                fi
                shift
                ;;
        esac
    done

    # 设置默认目标目录
    if [[ -z "$TARGET_DIR" ]]; then
        TARGET_DIR="$(pwd)"
    fi

    # 转换为绝对路径
    TARGET_DIR="$(cd "$TARGET_DIR" 2>/dev/null && pwd || echo "$TARGET_DIR")"
}

# 检测UV可用性
detect_uv_availability() {
    echo -e "${BLUE}🔍 检测UV包管理器...${NC}"

    if command -v uv >/dev/null 2>&1; then
        UV_AVAILABLE=true
        local uv_version
        uv_version=$(uv --version 2>&1 | grep -o '[0-9]\+\.[0-9]\+\.[0-9]\+' | head -1)
        echo -e "${GREEN}✅ UV已安装 (版本: ${uv_version:-未知})${NC}"
        echo -e "${CYAN}💡 UV可提供10-100倍的安装速度提升${NC}"
        return 0
    else
        UV_AVAILABLE=false
        echo -e "${YELLOW}⚠️  UV未安装${NC}"
        return 1
    fi
}

# 引导UV安装
guide_uv_installation() {
    echo -e "\n${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${CYAN}🚀 UV - 现代Python包管理器${NC}"
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    echo -e "\n${BLUE}UV的优势:${NC}"
    echo -e "  • ⚡ 安装速度提升10-100倍"
    echo -e "  • 🎯 更好的依赖解析，避免版本冲突"
    echo -e "  • 🔒 自动锁定依赖版本"
    echo -e "  • 🛠️  现代Python工作流最佳实践"

    echo -e "\n${BLUE}安装方法:${NC}"
    echo -e "  ${GREEN}Linux/macOS:${NC}"
    echo -e "    curl -LsSf https://astral.sh/uv/install.sh | sh"
    echo -e "\n  ${GREEN}Windows (PowerShell):${NC}"
    echo -e "    powershell -c \"irm https://astral.sh/uv/install.ps1 | iex\""
    echo -e "\n  ${GREEN}使用pip:${NC}"
    echo -e "    pip install uv"

    echo -e "\n${BLUE}安装后:${NC}"
    echo -e "  重新运行此脚本，将自动使用UV进行快速安装"

    echo -e "\n${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    echo -e "\n${YELLOW}是否现在安装UV? (y/N)${NC}"
    read -r response
    if [[ "$response" =~ ^[Yy]$ ]]; then
        echo -e "\n${BLUE}正在安装UV...${NC}"
        if curl -LsSf https://astral.sh/uv/install.sh | sh; then
            echo -e "${GREEN}✅ UV安装成功！${NC}"
            echo -e "${YELLOW}💡 请重启终端或运行: source ~/.bashrc (或 ~/.zshrc)${NC}"
            return 0
        else
            echo -e "${RED}❌ UV安装失败${NC}"
            echo -e "${YELLOW}将继续使用传统pip安装${NC}"
            return 1
        fi
    else
        echo -e "${YELLOW}继续使用传统pip安装${NC}"
        return 1
    fi
}

# 检测目标项目环境类型
detect_project_environment() {
    echo -e "\n${BLUE}🔍 检测目标项目环境...${NC}"

    local env_type="traditional"
    local indicators=()

    # 检查uv.lock
    if [[ -f "$TARGET_DIR/uv.lock" ]]; then
        env_type="uv-complete"
        indicators+=("uv.lock")
    fi

    # 检查pyproject.toml中的[tool.uv]
    if [[ -f "$TARGET_DIR/pyproject.toml" ]]; then
        if grep -q "\[tool\.uv\]" "$TARGET_DIR/pyproject.toml" 2>/dev/null; then
            if [[ "$env_type" == "traditional" ]]; then
                env_type="uv-partial"
            fi
            indicators+=("pyproject.toml[tool.uv]")
        fi
    fi

    # 检查.venv是否由UV创建
    if [[ -d "$TARGET_DIR/.venv" && -f "$TARGET_DIR/.venv/pyvenv.cfg" ]]; then
        if grep -q "uv" "$TARGET_DIR/.venv/pyvenv.cfg" 2>/dev/null; then
            indicators+=(".venv (UV创建)")
        fi
    fi

    # 输出检测结果
    case "$env_type" in
        uv-complete)
            echo -e "${GREEN}✅ 检测到UV完整环境${NC}"
            echo -e "${BLUE}环境指标: ${indicators[*]}${NC}"
            echo -e "${CYAN}💡 将使用UV进行依赖管理${NC}"
            ;;
        uv-partial)
            echo -e "${YELLOW}⚠️  检测到UV部分环境${NC}"
            echo -e "${BLUE}环境指标: ${indicators[*]}${NC}"
            echo -e "${CYAN}💡 建议完成UV环境配置${NC}"
            ;;
        traditional)
            echo -e "${BLUE}📦 传统Python环境${NC}"
            if [[ "$UV_AVAILABLE" == true ]]; then
                echo -e "${CYAN}💡 可以使用UV提升安装速度${NC}"
            fi
            ;;
    esac

    echo "$env_type"
}

# 检查uv.lock中的pre-commit版本
check_uv_lock_version() {
    local lock_file="$TARGET_DIR/uv.lock"
    local parser_script="$TOOLS_DIR/parse_uv_lock.py"

    # 检查uv.lock文件是否存在
    if [[ ! -f "$lock_file" ]]; then
        echo -e "${BLUE}📋 uv.lock文件不存在，将使用最新版本${NC}"
        LOCKED_PRECOMMIT_VERSION=""
        return 1
    fi

    echo -e "\n${BLUE}🔍 检查uv.lock中的pre-commit版本...${NC}"

    # 检查解析脚本是否存在
    if [[ ! -f "$parser_script" ]]; then
        echo -e "${YELLOW}⚠️  parse_uv_lock.py不存在，跳过版本锁定检查${NC}"
        LOCKED_PRECOMMIT_VERSION=""
        return 1
    fi

    # 使用parse_uv_lock.py解析版本
    local parse_result
    parse_result=$(python3 "$parser_script" "$TARGET_DIR" --json 2>/dev/null)
    if [[ $? -ne 0 ]]; then
        echo -e "${YELLOW}⚠️  解析uv.lock失败，将使用最新版本${NC}"
        LOCKED_PRECOMMIT_VERSION=""
        return 1
    fi

    # 提取pre-commit版本
    LOCKED_PRECOMMIT_VERSION=$(echo "$parse_result" | python3 -c "import sys, json; data = json.load(sys.stdin); print(data.get('pre_commit_version', ''))" 2>/dev/null)

    if [[ -n "$LOCKED_PRECOMMIT_VERSION" ]]; then
        echo -e "${GREEN}✅ 检测到锁定版本: pre-commit ${LOCKED_PRECOMMIT_VERSION}${NC}"
        echo -e "${CYAN}💡 将使用锁定版本以保持环境一致性${NC}"
        return 0
    else
        echo -e "${YELLOW}⚠️  uv.lock中未找到pre-commit，将使用最新版本${NC}"
        echo -e "${CYAN}💡 建议运行: uv add --dev pre-commit${NC}"
        LOCKED_PRECOMMIT_VERSION=""
        return 1
    fi
}

# 使用UV安装pre-commit
install_precommit_with_uv() {
    echo -e "\n${CYAN}🚀 使用UV安装pre-commit${NC}"

    # 检查uv.lock中的版本
    check_uv_lock_version
    local has_locked_version=$?

    # 尝试使用uv tool install (推荐方式)
    if uv tool list 2>/dev/null | grep -q "pre-commit"; then
        echo -e "${GREEN}✅ pre-commit已通过UV安装${NC}"
        local installed_version
        installed_version=$(uv tool run pre-commit --version 2>/dev/null | grep -o '[0-9]\+\.[0-9]\+\.[0-9]\+' || echo "未知")
        echo -e "${BLUE}当前版本: $installed_version${NC}"

        # 如果有锁定版本，检查是否一致
        if [[ $has_locked_version -eq 0 && -n "$LOCKED_PRECOMMIT_VERSION" ]]; then
            if [[ "$installed_version" != "$LOCKED_PRECOMMIT_VERSION" ]]; then
                echo -e "${YELLOW}⚠️  版本不匹配！${NC}"
                echo -e "${YELLOW}   已安装: $installed_version${NC}"
                echo -e "${YELLOW}   锁定版本: $LOCKED_PRECOMMIT_VERSION${NC}"
                echo -e "${CYAN}💡 建议: 使用 'uv tool install pre-commit==$LOCKED_PRECOMMIT_VERSION' 更新到锁定版本${NC}"
            else
                echo -e "${GREEN}✅ 版本与uv.lock一致${NC}"
            fi
        fi
        return 0
    fi

    echo -e "${BLUE}正在通过UV安装pre-commit...${NC}"

    # 构建安装命令（如果有锁定版本，使用指定版本）
    local install_cmd="uv tool install pre-commit"
    if [[ $has_locked_version -eq 0 && -n "$LOCKED_PRECOMMIT_VERSION" ]]; then
        install_cmd="uv tool install pre-commit==$LOCKED_PRECOMMIT_VERSION"
        echo -e "${CYAN}📌 使用锁定版本: $LOCKED_PRECOMMIT_VERSION${NC}"
    fi

    # 使用uv tool install (隔离安装，推荐)
    if $install_cmd; then
        echo -e "${GREEN}✅ pre-commit通过UV安装成功${NC}"
        local version
        version=$(uv tool run pre-commit --version 2>/dev/null | grep -o '[0-9]\+\.[0-9]\+\.[0-9]\+' || echo "未知")
        echo -e "${BLUE}安装版本: $version${NC}"
        if [[ $has_locked_version -eq 0 && -n "$LOCKED_PRECOMMIT_VERSION" ]]; then
            echo -e "${GREEN}✅ 已尊重uv.lock中的版本锁定${NC}"
        fi
        return 0
    else
        echo -e "${YELLOW}⚠️  uv tool install失败，尝试使用uv pip install${NC}"

        # 回退到uv pip install
        local pip_install_cmd="uv pip install pre-commit"
        if [[ $has_locked_version -eq 0 && -n "$LOCKED_PRECOMMIT_VERSION" ]]; then
            pip_install_cmd="uv pip install pre-commit==$LOCKED_PRECOMMIT_VERSION"
        fi

        if $pip_install_cmd; then
            echo -e "${GREEN}✅ pre-commit通过UV pip安装成功${NC}"
            if [[ $has_locked_version -eq 0 && -n "$LOCKED_PRECOMMIT_VERSION" ]]; then
                echo -e "${GREEN}✅ 已尊重uv.lock中的版本锁定${NC}"
            fi
            return 0
        else
            echo -e "${RED}❌ UV安装失败${NC}"
            return 1
        fi
    fi
}

# 使用传统pip安装pre-commit
install_precommit_with_pip() {
    echo -e "\n${BLUE}📦 使用传统pip安装pre-commit${NC}"

    if command -v pre-commit >/dev/null 2>&1; then
        local version
        version=$(pre-commit --version | grep -o '[0-9]\+\.[0-9]\+\.[0-9]\+')
        echo -e "${GREEN}✅ pre-commit已安装 (版本: $version)${NC}"
        return 0
    fi

    echo -e "${YELLOW}📥 正在安装pre-commit...${NC}"

    # 选择pip命令
    local pip_cmd="pip"
    if command -v pip3 >/dev/null 2>&1; then
        pip_cmd="pip3"
    fi

    if $pip_cmd install pre-commit --user; then
        echo -e "${GREEN}✅ pre-commit安装成功${NC}"
        return 0
    else
        echo -e "${RED}❌ pre-commit安装失败${NC}"
        echo -e "${YELLOW}💡 请手动安装: $pip_cmd install pre-commit${NC}"
        return 1
    fi
}

# 智能安装pre-commit
install_precommit() {
    if [[ "$SKIP_INSTALL" == true ]]; then
        echo -e "${YELLOW}跳过pre-commit工具安装${NC}"
        return 0
    fi

    echo -e "\n${BLUE}📦 检查pre-commit工具${NC}"

    # 检测UV可用性
    detect_uv_availability

    # 如果强制使用UV但UV不可用，引导安装
    if [[ "$USE_UV" == true && "$UV_AVAILABLE" == false ]]; then
        echo -e "\n${YELLOW}⚠️  您指定了--use-uv，但UV未安装${NC}"
        guide_uv_installation
        # 重新检测
        detect_uv_availability
    fi

    # 如果UV可用且未禁用，询问是否使用
    if [[ "$UV_AVAILABLE" == true && "$USE_UV" != false ]]; then
        if [[ "$USE_UV" != true ]]; then
            echo -e "\n${CYAN}💡 检测到UV可用，是否使用UV进行快速安装? (Y/n)${NC}"
            read -r response
            if [[ -z "$response" || "$response" =~ ^[Yy]$ ]]; then
                USE_UV=true
            else
                USE_UV=false
            fi
        fi

        if [[ "$USE_UV" == true ]]; then
            if install_precommit_with_uv; then
                return 0
            else
                echo -e "${YELLOW}⚠️  回退到传统pip安装${NC}"
                install_precommit_with_pip
                return $?
            fi
        fi
    fi

    # 使用传统pip安装
    install_precommit_with_pip
    return $?
}

# 备份现有配置文件
backup_existing_config() {
    local config_file="$1"
    local timestamp=$(date +%Y%m%d_%H%M%S)
    local backup_file="${config_file}.backup.${timestamp}"

    if [[ -f "$config_file" ]]; then
        if cp "$config_file" "$backup_file"; then
            echo -e "${GREEN}✅ 已备份现有配置: $(basename "$backup_file")${NC}"
            echo "$backup_file"
            return 0
        else
            echo -e "${RED}❌ 备份配置失败${NC}"
            return 1
        fi
    fi
    return 0
}

# 恢复备份配置文件
restore_backup_config() {
    local backup_file="$1"
    local original_file="${backup_file%%.backup.*}"

    if [[ ! -f "$backup_file" ]]; then
        echo -e "${RED}❌ 备份文件不存在: $backup_file${NC}"
        return 1
    fi

    echo -e "${YELLOW}🔄 恢复备份配置...${NC}"
    if cp "$backup_file" "$original_file"; then
        echo -e "${GREEN}✅ 已恢复配置: $(basename "$original_file")${NC}"
        echo -e "${BLUE}💡 备份文件保留: $(basename "$backup_file")${NC}"
        return 0
    else
        echo -e "${RED}❌ 恢复配置失败${NC}"
        return 1
    fi
}

# 清理旧备份文件
cleanup_old_backups() {
    local config_file="$1"
    local keep_count="${2:-5}"
    local backup_dir=$(dirname "$config_file")
    local backup_pattern="$(basename "$config_file").backup.*"

    echo -e "${BLUE}🧹 清理旧备份文件（保留最近${keep_count}个）${NC}"

    local backup_files
    backup_files=$(ls -t "$backup_dir"/$backup_pattern 2>/dev/null)

    if [[ -z "$backup_files" ]]; then
        echo -e "${BLUE}📝 无备份文件需要清理${NC}"
        return 0
    fi

    local total_count
    total_count=$(echo "$backup_files" | wc -l)

    if [[ $total_count -le $keep_count ]]; then
        echo -e "${GREEN}✅ 备份文件数量合理（${total_count}个）${NC}"
        return 0
    fi

    local delete_count=$((total_count - keep_count))
    echo -e "${YELLOW}🗑️  删除${delete_count}个旧备份...${NC}"

    echo "$backup_files" | tail -n "$delete_count" | while read -r old_backup; do
        if rm -f "$old_backup"; then
            echo -e "  ${GREEN}✓${NC} 已删除: $(basename "$old_backup")"
        else
            echo -e "  ${RED}✗${NC} 删除失败: $(basename "$old_backup")"
        fi
    done

    echo -e "${GREEN}✅ 备份清理完成${NC}"
    return 0
}

# 复制配置文件（复用setup_precommit.sh的逻辑）
copy_config_files() {
    echo -e "\n${BLUE}📋 部署配置文件${NC}"

    local config_file="$TARGET_DIR/.pre-commit-config.yaml"

    # 检查配置文件是否存在
    if [[ -f "$config_file" ]]; then
        if [[ "$FORCE_OVERWRITE" == true ]]; then
            backup_existing_config "$config_file"
            if cp "$CONFIG_DIR/.pre-commit-config.yaml" "$config_file"; then
                echo -e "${GREEN}✅ 已覆盖 .pre-commit-config.yaml${NC}"
            else
                echo -e "${RED}❌ 覆盖配置文件失败${NC}"
                exit 1
            fi
        else
            echo -e "${BLUE}🔍 检测到现有配置文件${NC}"
            echo -e "${YELLOW}配置文件已存在，跳过复制（使用--force强制覆盖）${NC}"
        fi
    else
        if cp "$CONFIG_DIR/.pre-commit-config.yaml" "$config_file"; then
            echo -e "${GREEN}✅ 已复制 .pre-commit-config.yaml${NC}"
        else
            echo -e "${RED}❌ 复制配置文件失败${NC}"
            exit 1
        fi
    fi

    # 复制markdownlint配置
    if [[ -f "$CONFIG_DIR/.markdownlint.yaml" ]]; then
        local markdownlint_config="$TARGET_DIR/.markdownlint.yaml"
        if [[ ! -f "$markdownlint_config" ]]; then
            cp "$CONFIG_DIR/.markdownlint.yaml" "$markdownlint_config"
            echo -e "${GREEN}✅ 已复制 .markdownlint.yaml${NC}"
        fi
    fi
}

# 安装pre-commit hooks
install_hooks() {
    echo -e "\n${BLUE}🔧 安装pre-commit hooks${NC}"

    cd "$TARGET_DIR"

    if pre-commit install; then
        echo -e "${GREEN}✅ Pre-commit hooks安装成功${NC}"
    else
        echo -e "${RED}❌ Pre-commit hooks安装失败${NC}"
        exit 1
    fi
}

# 显示使用说明
show_usage_guide() {
    echo -e "\n${GREEN}🎉 Pre-commit配置完成！${NC}"
    echo -e "\n${BLUE}📝 使用指南:${NC}"
    echo -e "
${YELLOW}日常使用:${NC}
  git add <文件>
  git commit -m \"提交信息\"  # 自动运行检查和修复

${YELLOW}手动运行检查:${NC}
  pre-commit run --all-files

${YELLOW}更新工具版本:${NC}
  pre-commit autoupdate
"

    if [[ "$USE_UV" == true ]]; then
        echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
        echo -e "${CYAN}🚀 UV模式已启用${NC}"
        echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
        echo -e "\n${BLUE}UV相关命令:${NC}"
        echo -e "  uv tool list              # 查看已安装的工具"
        echo -e "  uv tool upgrade pre-commit  # 升级pre-commit"
        echo -e "  uv --help                 # UV帮助信息"
    fi
}

# 检查前置条件
check_prerequisites() {
    echo -e "\n${BLUE}🔍 检查前置条件${NC}"

    # 检查目标目录
    if [[ ! -d "$TARGET_DIR" ]]; then
        echo -e "${RED}❌ 目标目录不存在: $TARGET_DIR${NC}"
        exit 1
    fi

    # 检查源配置文件
    if [[ ! -f "$CONFIG_DIR/.pre-commit-config.yaml" ]]; then
        echo -e "${RED}❌ 源配置文件不存在: $CONFIG_DIR/.pre-commit-config.yaml${NC}"
        exit 1
    fi

    # 检查Git仓库（可选）
    if [[ ! -d "$TARGET_DIR/.git" ]]; then
        echo -e "${YELLOW}⚠️  目标目录不是Git仓库，建议先运行: git init${NC}"
    fi

    # 检查Python
    if ! command -v python3 >/dev/null 2>&1; then
        echo -e "${RED}❌ 需要Python 3环境${NC}"
        exit 1
    fi

    echo -e "${GREEN}✅ 前置条件检查通过${NC}"
}

# 主函数
main() {
    echo -e "${PURPLE}🚀 Pre-commit Hook智能部署工具 (UV集成版本)${NC}"
    echo -e "${BLUE}将当前仓库的pre-commit配置复制到其他项目${NC}"

    parse_args "$@"

    # Dry-run模式：仅验证，不部署
    if [[ "$DRY_RUN" == true ]]; then
        echo -e "\n${PURPLE}🧪 Dry-run模式: 零风险部署验证${NC}"
        echo -e "${BLUE}此模式不会修改任何文件，仅进行兼容性检查${NC}\n"
        check_prerequisites
        detect_uv_availability
        detect_project_environment
        echo -e "\n${GREEN}✅ Dry-run验证完成！${NC}"
        echo -e "${BLUE}可以安全部署${NC}"
        exit 0
    fi

    # 设置错误trap
    trap 'handle_deployment_error' ERR

    # 正常部署流程
    check_prerequisites
    detect_project_environment
    install_precommit
    copy_config_files
    install_hooks
    show_usage_guide

    # 清理旧备份
    if [[ -n "$BACKUP_FILE" ]]; then
        local config_file="${BACKUP_FILE%%.backup.*}"
        cleanup_old_backups "$config_file" 5
    fi

    echo -e "\n${GREEN}✨ 部署完成！${NC}"

    # 取消trap
    trap - ERR
}

# 执行主函数
main "$@"
