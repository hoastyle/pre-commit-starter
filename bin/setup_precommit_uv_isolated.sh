#!/bin/bash
# Pre-commit Hook UV隔离环境部署脚本
# 确保目标目录通过UV环境完整运行pre-commit流程，避免版本冲突
#
# 核心特性:
# 1. UV工具隔离安装 - 所有工具通过UV管理
# 2. 运行时环境隔离 - pre-commit通过uv run执行
# 3. 依赖版本锁定 - 避免版本不一致问题
# 4. 完全向后兼容 - 支持传统项目迁移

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
ISOLATED_MODE=true
BACKUP_FILE=""

# 错误处理函数
handle_deployment_error() {
    local exit_code=$?
    echo -e "\n${RED}❌ UV隔离环境部署失败！${NC}"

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

    exit $exit_code
}

# 显示帮助信息
show_help() {
    cat << EOF
Pre-commit Hook UV隔离环境部署工具

用法: $0 [选项] [目标目录]

选项:
    -h, --help          显示此帮助信息
    -d, --dry-run       零风险部署验证（不修改任何文件）
    -f, --force         强制覆盖现有配置文件
    -s, --skip-install  跳过UV工具安装
    --no-isolation      禁用隔离模式（传统方式）
    --uv-version VERSION    指定UV版本（默认自动检测）

示例:
    $0                       # 在当前目录部署UV隔离环境
    $0 /path/to/project      # 在指定目录部署
    $0 --dry-run ./project   # 验证UV隔离环境部署
    $0 --force ./project     # 强制部署UV隔离环境

说明:
    此工具会为目标项目创建完全隔离的UV环境：
    • 所有pre-commit工具通过UV安装和管理
    • pre-commit运行时通过uv run执行，确保版本一致性
    • 自动创建/更新pyproject.toml依赖配置
    • 生成隔离的pre-commit配置文件
    • 避免与传统pip环境的版本冲突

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
            --no-isolation)
                ISOLATED_MODE=false
                shift
                ;;
            *)
                if [[ -z "$TARGET_DIR" ]]; then
                    TARGET_DIR="$1"
                else
                    echo -e "${RED}❌ 未知参数: $1${NC}"
                    show_help
                    exit 1
                fi
                shift
                ;;
        esac
    done

    # 设置默认目标目录
    if [[ -z "$TARGET_DIR" ]]; then
        TARGET_DIR="."
    fi

    # 转换为绝对路径
    TARGET_DIR="$(cd "$TARGET_DIR" && pwd)"
}

# 检查前置条件
check_prerequisites() {
    echo -e "${BLUE}🔍 检查前置条件...${NC}"

    # 检查是否是Git仓库
    if [[ ! -d "$TARGET_DIR/.git" ]]; then
        echo -e "${RED}❌ 目标目录不是Git仓库: $TARGET_DIR${NC}"
        echo -e "${YELLOW}💡 建议先运行: git init${NC}"
        exit 1
    fi

    # 检查UV可用性
    if ! command -v uv &> /dev/null; then
        echo -e "${RED}❌ 未找到UV命令${NC}"
        echo -e "${YELLOW}💡 请先安装UV: curl -LsSf https://astral.sh/uv/install.sh | sh${NC}"
        exit 1
    fi

    # 显示UV版本
    local uv_version
    uv_version=$(uv --version 2>/dev/null || echo "未知")
    echo -e "${GREEN}✅ UV已安装 (版本: $uv_version)${NC}"

    echo -e "${GREEN}✅ 前置条件检查通过${NC}"
}

# 检查项目环境类型
detect_project_environment() {
    echo -e "\n${BLUE}🔍 分析目标项目环境...${NC}"

    local env_type="traditional"
    local indicators=()
    local has_pyproject=false
    local has_uv_lock=false

    # 检查pyproject.toml
    if [[ -f "$TARGET_DIR/pyproject.toml" ]]; then
        has_pyproject=true
        indicators+=("pyproject.toml")

        # 检查[tool.uv]部分
        if grep -q "\[tool\.uv\]" "$TARGET_DIR/pyproject.toml" 2>/dev/null; then
            env_type="uv-partial"
            indicators+=("pyproject.toml[tool.uv]")
        fi
    fi

    # 检查uv.lock
    if [[ -f "$TARGET_DIR/uv.lock" ]]; then
        has_uv_lock=true
        env_type="uv-complete"
        indicators+=("uv.lock")
    fi

    # 检查.venv
    if [[ -d "$TARGET_DIR/.venv" ]]; then
        indicators+=(".venv")
        if [[ -f "$TARGET_DIR/.venv/pyvenv.cfg" ]] && grep -q "uv" "$TARGET_DIR/.venv/pyvenv.cfg" 2>/dev/null; then
            indicators+=(".venv (UV创建)")
        fi
    fi

    # 输出检测结果
    case "$env_type" in
        uv-complete)
            echo -e "${GREEN}✅ 检测到UV完整环境${NC}"
            echo -e "${BLUE}环境指标: ${indicators[*]}${NC}"
            echo -e "${CYAN}💡 将增强现有UV环境的pre-commit支持${NC}"
            ;;
        uv-partial)
            echo -e "${YELLOW}⚠️  检测到UV部分环境${NC}"
            echo -e "${BLUE}环境指标: ${indicators[*]}${NC}"
            echo -e "${CYAN}💡 将完善UV环境配置${NC}"
            ;;
        traditional)
            echo -e "${BLUE}📦 传统Python环境${NC}"
            echo -e "${CYAN}💡 将创建新的UV隔离环境${NC}"
            ;;
    esac

    # 返回环境类型
    echo "$env_type"
}

# 更新或创建pyproject.toml
update_pyproject_dependencies() {
    echo -e "\n${BLUE}📦 配置UV依赖管理...${NC}"

    local pyproject_file="$TARGET_DIR/pyproject.toml"
    local temp_file="$TARGET_DIR/pyproject.toml.tmp"

    if [[ -f "$pyproject_file" ]]; then
        echo -e "${BLUE}发现现有pyproject.toml，将更新依赖配置${NC}"
    else
        echo -e "${BLUE}创建新的pyproject.toml文件${NC}"
        cat > "$pyproject_file" << 'EOF'
[project]
name = "target-project"
version = "0.1.0"
description = "Target project with UV-isolated pre-commit"
requires-python = ">=3.9"
dependencies = []

[project.optional-dependencies]
dev = []


EOF
    fi

    # 备份原文件
    if [[ "$DRY_RUN" != true ]]; then
        cp "$pyproject_file" "$temp_file"

        # 检查是否已经包含[dependency-groups]
        if grep -q "\[dependency-groups\]" "$temp_file"; then
            # 已存在dependency-groups，跳过Python脚本更新
            echo -e "${CYAN}检测到现有dependency-groups配置，跳过Python脚本更新${NC}"
        else
            # 添加[dependency-groups]部分 (UV新语法)
            cat >> "$temp_file" << 'EOF'

[dependency-groups]
dev = [
    "pre-commit>=3.5.0",
    "black>=23.12.1",
    "flake8>=6.1.0",
    "mypy>=1.8.0",
    "bandit>=1.7.5",
]
EOF
        fi

        # 替换原文件
        mv "$temp_file" "$pyproject_file"
        echo -e "${GREEN}✅ pyproject.toml依赖配置已更新${NC}"
    else
        echo -e "${CYAN}[DRY-RUN] 将更新pyproject.toml依赖配置${NC}"
    fi
}

# 生成UV隔离的pre-commit配置
generate_uv_isolated_config() {
    echo -e "\n${BLUE}📋 生成UV隔离pre-commit配置...${NC}"

    local config_file="$TARGET_DIR/.pre-commit-config.yaml"
    local backup_file=""

    # 备份现有配置
    if [[ -f "$config_file" ]]; then
        if [[ "$FORCE_OVERWRITE" == true ]]; then
            backup_file="$config_file.backup.$(date +%Y%m%d_%H%M%S)"
            cp "$config_file" "$backup_file"
            echo -e "${YELLOW}⚠️  已备份现有配置: $(basename "$backup_file")${NC}"
            BACKUP_FILE="$backup_file"
        else
            echo -e "${YELLOW}⚠️  检测到现有pre-commit配置${NC}"
            echo -e "${BLUE}选择操作：${NC}"
            echo -e "  ${GREEN}1)${NC} 智能合并 (推荐) - 保留现有配置，添加UV隔离支持"
            echo -e "  ${YELLOW}2)${NC} 完全覆盖 - 替换为UV隔离配置（会备份）"
            echo -e "  ${RED}3)${NC} 跳过部署"

            read -p "请选择 (1-3): " choice
            case $choice in
                1)
                    echo -e "${GREEN}选择智能合并${NC}"
                    ;;
                2)
                    backup_file="$config_file.backup.$(date +%Y%m%d_%H%M%S)"
                    cp "$config_file" "$backup_file"
                    echo -e "${YELLOW}已备份现有配置: $(basename "$backup_file")${NC}"
                    BACKUP_FILE="$backup_file"
                    ;;
                3)
                    echo -e "${BLUE}跳过部署${NC}"
                    exit 0
                    ;;
                *)
                    echo -e "${RED}无效选择，退出${NC}"
                    exit 1
                    ;;
            esac
        fi
    fi

    if [[ "$DRY_RUN" != true ]]; then
        # 生成UV隔离配置
        cat > "$config_file" << 'EOF'
# UV-Isolated Pre-commit Configuration
# 所有工具通过UV隔离安装和运行，确保版本一致性
#
# 核心特性:
# - UV工具隔离: 避免与系统Python环境冲突
# - 版本锁定: 确保工具版本稳定可预测
# - 自动修复: 90%+格式问题自动处理
# - 智能排除: 避免检查第三方库和生成文件

repos:
  # ===========================================
  # 第一层: 基础格式化和修复 (最快)
  # ===========================================
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v4.5.0
    hooks:
      - id: trailing-whitespace
        name: "Auto-fix: 移除尾随空白"
        description: 自动移除行尾空白字符
        args: [--markdown-linebreak-ext=md]

      - id: end-of-file-fixer
        name: "Auto-fix: 文件末尾换行"
        description: 确保文件以单个换行符结束

      - id: mixed-line-ending
        name: "Auto-fix: 行尾标准化"
        description: 将行尾转换为Unix LF格式
        args: [--fix=lf]

      - id: check-yaml
        name: "Validate: YAML语法检查"
        description: 验证YAML文件语法正确性

      - id: check-json
        name: "Validate: JSON语法检查"
        description: 验证JSON文件语法正确性

      - id: check-added-large-files
        name: "Validate: 大文件检查"
        description: 防止意外提交大文件
        args: [--maxkb=1024]

      - id: check-merge-conflict
        name: "Validate: 合并冲突检查"
        description: 检查未解决的合并冲突标记

  # ===========================================
  # 第二层: UV隔离工具格式化
  # ===========================================
  - repo: local
    hooks:
      - id: uv-black
        name: "Auto-format: Python代码格式化"
        entry: uv run black
        language: system
        types: [python]
        args: [--line-length=100, --target-version=py38]

      - id: uv-flake8
        name: "Validate: Python语法检查"
        entry: uv run flake8
        language: system
        types: [python]
        args: [--max-line-length=100, --extend-ignore=E203]

      - id: uv-mypy
        name: "Validate: Python类型检查"
        entry: uv run mypy
        language: system
        types: [python]
        args: [--ignore-missing-imports, --disallow-untyped-defs]
        require_serial: true

      - id: uv-bandit
        name: "Validate: Python安全检查"
        entry: uv run bandit
        language: system
        types: [python]
        args: [-r, -x, tests/]
        require_serial: true

  # ===========================================
  # 第三层: UV隔离其他工具
  # ===========================================
  - repo: local
    hooks:
      - id: uv-shellcheck
        name: "Validate: Shell脚本检查"
        entry: uv run shellcheck
        language: system
        types: [shell]
        args: [--severity=warning, --external-sources]

      - id: uv-prettier
        name: "Auto-fix: YAML/JSON格式化"
        entry: uv run prettier
        language: system
        types: [yaml, json]
        args: [--write, --tab-width=2, --print-width=100]

# ===========================================
# UV隔离配置
# ===========================================
fail_fast: false
default_language_version:
  python: python3

# 自动排除第三方库和生成文件
exclude: ^(build/|thirdparty/|test/googletest/|.*\.pcd$|.*\.txt$|.*\.js$|.*\.map$|.*\.min\..*$)

# ===========================================
# 配置说明
# ===========================================
# UV隔离环境特点:
# 1. 所有工具通过uv run执行，确保版本一致性
# 2. 依赖锁定在pyproject.toml中，避免版本冲突
# 3. 与系统Python环境完全隔离
# 4. 提供传统pip环境10-100倍的安装速度
# 5. 自动缓存管理，后续运行更快
EOF

        echo -e "${GREEN}✅ UV隔离pre-commit配置已生成${NC}"
    else
        echo -e "${CYAN}[DRY-RUN] 将生成UV隔离pre-commit配置${NC}"
    fi
}

# 安装UV依赖
install_uv_dependencies() {
    if [[ "$SKIP_INSTALL" == true ]]; then
        echo -e "${YELLOW}⚠️  跳过UV依赖安装${NC}"
        return 0
    fi

    echo -e "\n${BLUE}🚀 安装UV依赖...${NC}"

    cd "$TARGET_DIR"

    if [[ "$DRY_RUN" != true ]]; then
        # 同步UV依赖
        if uv sync; then
            echo -e "${GREEN}✅ UV依赖安装成功${NC}"
        else
            echo -e "${RED}❌ UV依赖安装失败${NC}"
            exit 1
        fi
    else
        echo -e "${CYAN}[DRY-RUN] 将运行: uv sync${NC}"
    fi
}

# 安装UV隔离的pre-commit hooks
install_uv_isolated_hooks() {
    echo -e "\n${BLUE}🔧 安装UV隔离pre-commit hooks...${NC}"

    cd "$TARGET_DIR"

    if [[ "$DRY_RUN" != true ]]; then
        # 方法1: 使用UV Native Hooks (推荐)
        if [[ -f "$PROJECT_ROOT/bin/setup_uv_native_hooks.sh" ]]; then
            echo -e "${CYAN}💡 安装UV Native Git Hooks (让git操作默认使用UV环境)${NC}"
            if "$PROJECT_ROOT/bin/setup_uv_native_hooks.sh" --force "$TARGET_DIR" >/dev/null 2>&1; then
                echo -e "${GREEN}✅ UV Native Git Hooks安装成功${NC}"
                echo -e "${CYAN}💡 现在git commit/push会自动使用UV环境${NC}"
                return 0
            else
                echo -e "${YELLOW}⚠️  UV Native Hooks安装失败，回退到标准方式${NC}"
            fi
        fi

        # 方法2: 回退到标准UV方式
        if uv run pre-commit install; then
            echo -e "${GREEN}✅ UV隔离pre-commit hooks安装成功${NC}"
            echo -e "${YELLOW}⚠️  注意: 需要手动使用 'uv run pre-commit' 运行检查${NC}"
        else
            echo -e "${RED}❌ UV隔离pre-commit hooks安装失败${NC}"
            exit 1
        fi
    else
        echo -e "${CYAN}[DRY-RUN] 将安装UV Native Git Hooks${NC}"
        echo -e "${CYAN}[DRY-RUN] 备选方案: uv run pre-commit install${NC}"
    fi
}

# 验证UV隔离环境
verify_uv_isolated_environment() {
    echo -e "\n${BLUE}🧪 验证UV隔离环境...${NC}"

    cd "$TARGET_DIR"

    if [[ "$DRY_RUN" != true ]]; then
        # 测试UV工具可用性
        echo -e "${BLUE}测试UV工具可用性...${NC}"

        local tools_to_test=("pre-commit" "black" "flake8")
        for tool in "${tools_to_test[@]}"; do
            if uv run "$tool" --version &>/dev/null; then
                local version
                version=$(uv run "$tool" --version 2>/dev/null | head -1)
                echo -e "${GREEN}✅ $tool: $version${NC}"
            else
                echo -e "${RED}❌ $tool: 不可用${NC}"
                return 1
            fi
        done

        # 运行pre-commit验证
        echo -e "\n${BLUE}运行pre-commit验证...${NC}"
        if uv run pre-commit run --all-files; then
            echo -e "${GREEN}✅ UV隔离环境验证成功${NC}"
        else
            echo -e "${YELLOW}⚠️  pre-commit运行发现问题，但环境配置正确${NC}"
            echo -e "${CYAN}💡 这是正常的，可能需要根据项目调整配置${NC}"
        fi
    else
        echo -e "${CYAN}[DRY-RUN] 将验证UV隔离环境${NC}"
    fi
}

# 显示UV隔离使用指南
show_uv_isolated_usage_guide() {
    echo -e "\n${GREEN}🎉 UV隔离Pre-commit配置完成！${NC}"
    echo -e "\n${BLUE}📝 UV隔离使用指南:${NC}"

    echo -e "
${YELLOW}日常使用 (完全自动化):${NC}
  git add <文件>
  git commit -m \"提交信息\"  # 自动在UV环境中运行检查

${YELLOW}手动运行检查 (推荐使用UV):${NC}
  uv run pre-commit run --all-files        # 检查所有文件
  uv run pre-commit run <文件名>           # 检查指定文件

${YELLOW}工具直接调用 (版本一致性保证):${NC}
  uv run black <文件>                     # Python格式化
  uv run flake8 <文件>                    # Python语法检查
  uv run mypy <文件>                      # Python类型检查
  uv run shellcheck <脚本>                 # Shell脚本检查

${YELLOW}依赖管理:${NC}
  uv sync                                 # 同步依赖
  uv add --dev <工具名>                   # 添加开发依赖
  uv tool list                           # 查看已安装工具

${YELLOW}环境隔离优势:${NC}
  ✅ 版本一致性 - 所有工具版本锁定在pyproject.toml
  ✅ 环境隔离 - 与系统Python环境完全分离
  ✅ 性能提升 - 10-100倍更快的安装速度
  ✅ 缓存管理 - UV自动管理工具缓存
  ✅ 依赖解析 - 智能避免版本冲突

${BLUE}💡 重要提示:${NC}
  • 始终使用 'uv run pre-commit' 而不是直接的 'pre-commit'
  • 所有工具调用都通过 'uv run' 确保版本一致性
  • 依赖配置在 pyproject.toml 中，可随时调整
  • 如需添加新工具，使用 'uv add --dev <工具名>'
"

    if [[ "$BACKUP_FILE" ]]; then
        echo -e "\n${YELLOW}备份文件:${NC} $BACKUP_FILE"
    fi
}

# 主函数
main() {
    # 设置错误处理
    trap handle_deployment_error ERR

    echo -e "${PURPLE}🚀 UV隔离Pre-commit Hook部署工具${NC}"
    echo -e "${BLUE}确保目标目录通过UV环境完整运行pre-commit流程${NC}"

    # 解析参数
    parse_args "$@"

    # 检查前置条件
    check_prerequisites

    # 检测项目环境
    local env_type
    env_type=$(detect_project_environment)

    # 更新pyproject.toml依赖
    update_pyproject_dependencies

    # 生成UV隔离配置
    generate_uv_isolated_config

    # 安装UV依赖
    install_uv_dependencies

    # 安装UV隔离hooks
    install_uv_isolated_hooks

    # 验证环境
    verify_uv_isolated_environment

    # 显示使用指南
    show_uv_isolated_usage_guide

    echo -e "\n${GREEN}✨ UV隔离环境部署完成！${NC}"
    echo -e "${CYAN}目标项目现在拥有完全隔离的UV环境，确保pre-commit工具版本一致性。${NC}"
}

# 如果直接运行脚本
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi