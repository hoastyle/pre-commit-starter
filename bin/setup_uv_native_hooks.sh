#!/bin/bash
# UV Native Git Hooks安装脚本
# 确保git commit/push等操作默认调用UV环境
#
# 核心功能:
# 1. 替换标准pre-commit hooks为UV包装器
# 2. 确保所有Git操作自动使用uv run
# 3. 保持完全透明的用户体验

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
TARGET_DIR=""
FORCE_REINSTALL=false

# 显示帮助信息
show_help() {
    cat << EOF
UV Native Git Hooks安装工具

用法: $0 [选项] [目标目录]

选项:
    -h, --help          显示此帮助信息
    -f, --force         强制重新安装hooks
    --uninstall         卸载UV hooks，恢复标准hooks

示例:
    $0                       # 在当前目录安装UV native hooks
    $0 /path/to/project      # 在指定目录安装
    $0 --force ./project     # 强制重新安装

说明:
    此工具会替换标准的pre-commit hooks，确保：
    • git commit 自动使用 'uv run pre-commit'
    • git push 自动使用 'uv run pre-commit'
    • 完全透明的用户体验，无需改变操作习惯
    • 保持所有pre-commit功能的完整性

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
            -f|--force)
                FORCE_REINSTALL=true
                shift
                ;;
            --uninstall)
                UNINSTALL=true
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
        exit 1
    fi

    # 检查UV可用性
    if ! command -v uv &> /dev/null; then
        echo -e "${RED}❌ 未找到UV命令${NC}"
        echo -e "${YELLOW}💡 请先安装UV: curl -LsSf https://astral.sh/uv/install.sh | sh${NC}"
        exit 1
    fi

    # 检查pre-commit是否通过UV安装
    if ! uv run pre-commit --version &> /dev/null; then
        echo -e "${YELLOW}⚠️  pre-commit未通过UV安装${NC}"
        echo -e "${CYAN}💡 建议先运行: uv tool install pre-commit${NC}"
    fi

    echo -e "${GREEN}✅ 前置条件检查通过${NC}"
}

# 创建UV包装器脚本
create_uv_wrapper() {
    local hook_name="$1"
    local hook_file="$TARGET_DIR/.git/hooks/$hook_name"
    local wrapper_file="$TARGET_DIR/.git/hooks/$hook_name.uv-wrapper"

    echo -e "${BLUE}🔧 创建UV包装器: $hook_name${NC}"

    # 创建UV包装器脚本
    cat > "$wrapper_file" << EOF
#!/bin/bash
# UV Native Pre-commit Hook Wrapper for $hook_name
# 自动通过UV环境执行pre-commit操作

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# 检查UV可用性
if ! command -v uv &> /dev/null; then
    echo -e "\${RED}❌ UV未安装，无法运行UV Native pre-commit hooks\${NC}"
    echo -e "\${YELLOW}💡 请安装UV: curl -LsSf https://astral.sh/uv/install.sh | sh\${NC}"
    exit 1
fi

# 切换到项目根目录
cd "\$(dirname "\$0")/../.."

# 检查是否有pyproject.toml
if [[ ! -f "pyproject.toml" ]]; then
    echo -e "\${YELLOW}⚠️  未找到pyproject.toml，尝试使用标准pre-commit\${NC}"
    if command -v pre-commit &> /dev/null; then
        exec pre-commit "$hook_name" "\$@"
    else
        echo -e "\${RED}❌ pre-commit未安装\${NC}"
        exit 1
    fi
fi

# 执行UV包装的pre-commit
echo -e "\${BLUE}🚀 UV Native $hook_name hook\${NC}"
if [[ "$hook_name" == "pre-commit" ]]; then
    if uv run pre-commit run "\$@"; then
        echo -e "\${GREEN}✅ $hook_name hook完成\${NC}"
    else
        exit_code=\$?
        echo -e "\${RED}❌ $hook_name hook失败 (退出码: \$exit_code)\${NC}"
        exit \$exit_code
    fi
else
    if uv run pre-commit "$hook_name" "\$@"; then
        echo -e "\${GREEN}✅ $hook_name hook完成\${NC}"
    else
        exit_code=\$?
        echo -e "\${RED}❌ $hook_name hook失败 (退出码: \$exit_code)\${NC}"
        exit \$exit_code
    fi
fi
EOF

    # 设置执行权限
    chmod +x "$wrapper_file"

    # 备份原始hook（如果存在）
    if [[ -f "$hook_file" ]]; then
        if [[ "$FORCE_REINSTALL" != true ]]; then
            echo -e "${YELLOW}⚠️  检测到现有的$hook_name hook${NC}"
            echo -e "${BLUE}选择操作：${NC}"
            echo -e "  ${GREEN}1)${NC} 备份并替换为UV包装器 (推荐)"
            echo -e "  ${YELLOW}2)${NC} 保留现有hook"
            echo -e "  ${RED}3)${NC} 取消操作"

            read -p "请选择 (1-3): " choice
            case $choice in
                1)
                    cp "$hook_file" "$hook_file.backup.$(date +%Y%m%d_%H%M%S)"
                    echo -e "${GREEN}✅ 已备份原始hook${NC}"
                    ;;
                2)
                    echo -e "${YELLOW}保留现有hook${NC}"
                    return 0
                    ;;
                3)
                    echo -e "${BLUE}取消操作${NC}"
                    exit 0
                    ;;
                *)
                    echo -e "${RED}无效选择，退出${NC}"
                    exit 1
                    ;;
            esac
        else
            cp "$hook_file" "$hook_file.backup.$(date +%Y%m%d_%H%M%S)"
            echo -e "${YELLOW}已强制备份现有hook${NC}"
        fi
    fi

    # 创建UV包装的hook
    cat > "$hook_file" << EOF
#!/bin/bash
# UV Native Pre-commit Hook for $hook_name
# This is a wrapper that ensures the hook runs in UV environment

# 执行UV包装器
exec "\$(dirname "\$0")/$hook_name.uv-wrapper" "\$@"
EOF

    # 设置执行权限
    chmod +x "$hook_file"

    echo -e "${GREEN}✅ UV Native $hook_name hook已安装${NC}"
}

# 安装主要hooks
install_uv_native_hooks() {
    echo -e "\n${PURPLE}🔧 安装UV Native Git Hooks...${NC}"

    cd "$TARGET_DIR"

    # 主要的Git hooks列表 - 只安装pre-commit实际支持的hooks
    local hooks=(
        "pre-commit"
        "pre-push"
    )

    for hook in "${hooks[@]}"; do
        create_uv_wrapper "$hook"
    done

    echo -e "${GREEN}✅ UV Native Git Hooks安装完成${NC}"
}

# 恢复标准hooks
uninstall_uv_hooks() {
    echo -e "\n${PURPLE}🗑️  卸载UV Native Git Hooks...${NC}"

    cd "$TARGET_DIR/.git/hooks"

    # 查找并恢复备份的hooks
    for backup_file in *.backup.*; do
        if [[ -f "$backup_file" ]]; then
            local original_name="${backup_file%%.backup.*}"
            echo -e "${BLUE}恢复: $original_name${NC}"
            mv "$backup_file" "$original_name"
        fi
    done

    # 删除UV包装器
    for wrapper_file in *.uv-wrapper; do
        if [[ -f "$wrapper_file" ]]; then
            echo -e "${BLUE}删除UV包装器: $wrapper_file${NC}"
            rm "$wrapper_file"
        fi
    done

    echo -e "${GREEN}✅ UV Native Hooks已卸载${NC}"
}

# 验证UV hooks安装
verify_uv_hooks() {
    echo -e "\n${BLUE}🧪 验证UV Native Hooks...${NC}"

    cd "$TARGET_DIR"

    local hooks=("pre-commit" "pre-push")
    local all_good=true

    for hook in "${hooks[@]}"; do
        local hook_file=".git/hooks/$hook"
        if [[ -f "$hook_file" ]]; then
            # 检查是否是UV包装器
            if grep -q "uv run pre-commit" "$hook_file.uv-wrapper" 2>/dev/null; then
                echo -e "${GREEN}✅ $hook: UV Native hook已安装${NC}"
            else
                echo -e "${YELLOW}⚠️  $hook: 不是UV Native hook${NC}"
                all_good=false
            fi
        else
            echo -e "${RED}❌ $hook: hook文件不存在${NC}"
            all_good=false
        fi
    done

    if [[ "$all_good" == true ]]; then
        echo -e "\n${GREEN}🎉 所有UV Native Hooks验证通过！${NC}"
    else
        echo -e "\n${YELLOW}⚠️  部分hooks需要检查${NC}"
    fi
}

# 显示使用说明
show_usage_guide() {
    echo -e "\n${GREEN}🎉 UV Native Git Hooks配置完成！${NC}"
    echo -e "\n${BLUE}📝 使用说明:${NC}"

    echo -e "
${YELLOW}Git操作 (完全透明，无需改变习惯):${NC}
  git add <文件>
  git commit -m \"提交信息\"    # 自动使用UV环境运行pre-commit
  git push                   # 自动使用UV环境运行pre-push检查

${YELLOW}手动运行检查:${NC}
  git commit --no-verify -m \"消息\"    # 跳过hooks (如需要)
  uv run pre-commit run --all-files     # 手动运行完整检查

${YELLOW}Hook管理:${NC}
  ./bin/setup_uv_native_hooks.sh --force    # 重新安装hooks
  ./bin/setup_uv_native_hooks.sh --uninstall  # 卸载UV hooks

${YELLOW}验证安装:${NC}
  ls -la .git/hooks/                     # 查看所有hooks
  cat .git/hooks/pre-commit              # 查看pre-commit hook内容

${BLUE}💡 重要优势:${NC}
  ✅ 完全透明 - 无需改变现有Git操作习惯
  ✅ 版本一致 - 所有操作使用锁定的工具版本
  ✅ 环境隔离 - 与系统Python环境完全分离
  ✅ 自动回退 - 出错时自动备份原始hooks
  ✅ 跨平台支持 - 在任何支持UV的环境中工作

${CYAN}🔧 技术原理:${NC}
  Git hooks → UV包装器 → uv run pre-commit → 隔离环境执行
  这确保了所有Git触发的pre-commit操作都在UV环境中运行
"
}

# 主函数
main() {
    # 解析参数
    parse_args "$@"

    echo -e "${PURPLE}🚀 UV Native Git Hooks安装工具${NC}"
    echo -e "${BLUE}让git commit/push等操作默认调用UV环境${NC}"

    # 检查前置条件
    check_prerequisites

    # 根据操作类型执行
    if [[ "$UNINSTALL" == true ]]; then
        uninstall_uv_hooks
    else
        install_uv_native_hooks
        verify_uv_hooks
        show_usage_guide
    fi

    echo -e "\n${GREEN}✨ 操作完成！${NC}"
}

# 如果直接运行脚本
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi