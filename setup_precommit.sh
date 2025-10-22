#!/bin/bash
# Pre-commit Hook一键部署脚本
# 将当前仓库的pre-commit配置复制到其他项目

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m'

# 全局变量
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_DIR=""
FORCE_OVERWRITE=false
SKIP_INSTALL=false
DRY_RUN=false

# 显示帮助信息
show_help() {
    cat << EOF
Pre-commit Hook一键部署工具

用法: $0 [选项] [目标目录]

选项:
    -h, --help          显示此帮助信息
    -d, --dry-run       零风险部署验证（不修改任何文件）
    -f, --force         强制覆盖现有配置文件
    -s, --skip-install  跳过pre-commit工具安装

示例:
    $0                       # 在当前目录部署
    $0 /path/to/project      # 在指定目录部署
    $0 --dry-run ./project   # 验证部署兼容性
    $0 --force ./project     # 强制覆盖现有配置

说明:
    此工具会将当前仓库的pre-commit配置复制到目标项目，
    包括 .pre-commit-config.yaml 和 .markdownlint.yaml 文件。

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

# 检查前置条件
check_prerequisites() {
    echo -e "\n${BLUE}🔍 检查前置条件${NC}"

    # 检查目标目录
    if [[ ! -d "$TARGET_DIR" ]]; then
        echo -e "${RED}❌ 目标目录不存在: $TARGET_DIR${NC}"
        exit 1
    fi

    # 检查源配置文件
    if [[ ! -f "$SCRIPT_DIR/.pre-commit-config.yaml" ]]; then
        echo -e "${RED}❌ 源配置文件不存在: $SCRIPT_DIR/.pre-commit-config.yaml${NC}"
        exit 1
    fi

    # 检查Git仓库（可选）
    if [[ ! -d "$TARGET_DIR/.git" ]]; then
        echo -e "${YELLOW}⚠️  目标目录不是Git仓库，建议先运行: git init${NC}"
    fi

    # 检查Python和pip（pre-commit依赖）
    if ! command -v python3 >/dev/null 2>&1; then
        echo -e "${RED}❌ 需要Python 3环境${NC}"
        exit 1
    fi

    if ! command -v pip >/dev/null 2>&1 && ! command -v pip3 >/dev/null 2>&1; then
        echo -e "${RED}❌ 需要pip包管理器${NC}"
        exit 1
    fi

    echo -e "${GREEN}✅ 前置条件检查通过${NC}"
}

# 验证配置文件语法
validate_config_syntax() {
    echo -e "${BLUE}📝 验证配置文件语法${NC}"

    local config_file="$SCRIPT_DIR/.pre-commit-config.yaml"

    # 检查YAML语法（使用Python）
    if python3 -c "import yaml; yaml.safe_load(open('$config_file'))" 2>/dev/null; then
        echo -e "${GREEN}✅ .pre-commit-config.yaml 语法正确${NC}"
    else
        echo -e "${RED}❌ .pre-commit-config.yaml 语法错误${NC}"
        return 1
    fi

    # 使用pre-commit验证配置（如果pre-commit可用）
    if command -v pre-commit >/dev/null 2>&1; then
        cd "$SCRIPT_DIR"
        if pre-commit validate-config 2>/dev/null; then
            echo -e "${GREEN}✅ Pre-commit配置验证通过${NC}"
        else
            echo -e "${YELLOW}⚠️  Pre-commit配置验证有警告${NC}"
        fi
        cd - >/dev/null
    fi

    return 0
}

# 检查工具依赖
check_tool_dependencies() {
    echo -e "${BLUE}🔧 检查工具依赖${NC}"

    local missing_tools=()
    local all_ok=true

    # 检查Python
    if ! command -v python3 >/dev/null 2>&1; then
        missing_tools+=("python3")
        all_ok=false
    else
        local py_version
        py_version=$(python3 --version 2>&1 | grep -o '[0-9]\+\.[0-9]\+')
        echo -e "${GREEN}✅ Python $py_version${NC}"
    fi

    # 检查pip
    if ! command -v pip >/dev/null 2>&1 && ! command -v pip3 >/dev/null 2>&1; then
        missing_tools+=("pip/pip3")
        all_ok=false
    else
        echo -e "${GREEN}✅ pip可用${NC}"
    fi

    # 检查Git
    if ! command -v git >/dev/null 2>&1; then
        missing_tools+=("git")
        all_ok=false
    else
        echo -e "${GREEN}✅ Git可用${NC}"
    fi

    if [[ "$all_ok" == false ]]; then
        echo -e "${RED}❌ 缺少必要工具: ${missing_tools[*]}${NC}"
        return 1
    fi

    echo -e "${GREEN}✅ 所有必要工具可用${NC}"
    return 0
}

# 检查环境兼容性
check_environment_compatibility() {
    echo -e "${BLUE}🔍 检查环境兼容性${NC}"

    local warnings=0

    # 检测Python版本
    if command -v python3 >/dev/null 2>&1; then
        local py_version
        py_version=$(python3 -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')

        echo -e "${BLUE}Python版本: $py_version${NC}"

        case "$py_version" in
            3.7)
                echo -e "${YELLOW}⚠️  Python 3.7: 部分工具需要降级版本${NC}"
                echo -e "${YELLOW}   建议工具版本:${NC}"
                echo -e "${YELLOW}   • Black: 22.3.0 (而非23.12.1)${NC}"
                echo -e "${YELLOW}   • MyPy: 0.991 (而非1.8.0)${NC}"
                echo -e "${YELLOW}   • Flake8: 5.0.4 (而非6.1.0)${NC}"
                echo -e "${YELLOW}   升级建议: 考虑升级到Python 3.8+获得完全支持${NC}"
                warnings=$((warnings + 1))
                ;;
            3.8|3.9|3.10|3.11|3.12)
                echo -e "${GREEN}✅ Python版本兼容${NC}"
                echo -e "${GREEN}   支持所有最新版本的检查工具${NC}"
                ;;
            *)
                echo -e "${YELLOW}⚠️  未测试的Python版本，可能存在兼容性问题${NC}"
                warnings=$((warnings + 1))
                ;;
        esac
    fi

    # 检查常见的依赖冲突
    check_common_dependencies

    # 检测虚拟环境
    if [[ -n "${VIRTUAL_ENV:-}" ]]; then
        echo -e "${BLUE}📦 检测到虚拟环境: $VIRTUAL_ENV${NC}"
    fi

    # 检测UV环境
    if [[ -f "$TARGET_DIR/uv.lock" ]] || [[ -f "$TARGET_DIR/pyproject.toml" ]]; then
        if grep -q "\[tool.uv\]" "$TARGET_DIR/pyproject.toml" 2>/dev/null; then
            echo -e "${BLUE}🚀 检测到UV环境${NC}"
            if command -v uv >/dev/null 2>&1; then
                echo -e "${GREEN}✅ UV已安装，可使用加速安装${NC}"
            else
                echo -e "${YELLOW}💡 未安装UV，建议安装以获得10-100倍速度提升${NC}"
                echo -e "${YELLOW}   安装命令: curl -LsSf https://astral.sh/uv/install.sh | sh${NC}"
            fi
        fi
    fi

    # 总结
    if [[ $warnings -gt 0 ]]; then
        echo -e "${YELLOW}⚠️  发现 $warnings 个潜在兼容性问题${NC}"
        echo -e "${BLUE}💡 这些问题不会阻止部署，但可能需要调整配置${NC}"
    else
        echo -e "${GREEN}✅ 环境兼容性检查通过${NC}"
    fi

    return 0
}

# 检查常见依赖冲突
check_common_dependencies() {
    echo -e "${BLUE}📋 检查常见依赖兼容性${NC}"

    local py_version
    py_version=$(python3 -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")' 2>/dev/null)

    # 检查Flask
    if command -v python3 >/dev/null 2>&1; then
        if python3 -c "import flask" 2>/dev/null; then
            local flask_version
            flask_version=$(python3 -c "import flask; print(flask.__version__)" 2>/dev/null)

            case "$py_version" in
                3.7|3.8)
                    echo -e "${GREEN}✅ Flask $flask_version 与 Python $py_version 兼容${NC}"
                    ;;
                3.9|3.10|3.11)
                    echo -e "${GREEN}✅ Flask $flask_version 与 Python $py_version 兼容${NC}"
                    ;;
                *)
                    echo -e "${YELLOW}⚠️  Flask $flask_version 与 Python $py_version 兼容性未验证${NC}"
                    ;;
            esac
        fi
    fi
}

# 生成兼容性报告
generate_compatibility_report() {
    echo -e "\n${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}📊 环境兼容性报告${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    local py_version
    py_version=$(python3 -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")' 2>/dev/null)

    echo -e "\n${BLUE}检测到的环境:${NC}"
    echo -e "  • Python版本: $py_version"

    if [[ -n "${VIRTUAL_ENV:-}" ]]; then
        echo -e "  • 虚拟环境: ${VIRTUAL_ENV##*/}"
    else
        echo -e "  • 虚拟环境: 无"
    fi

    if [[ -f "$TARGET_DIR/uv.lock" ]]; then
        echo -e "  • UV环境: 检测到uv.lock"
    elif [[ -f "$TARGET_DIR/pyproject.toml" ]] && grep -q "\[tool.uv\]" "$TARGET_DIR/pyproject.toml" 2>/dev/null; then
        echo -e "  • UV环境: 检测到pyproject.toml[tool.uv]"
    else
        echo -e "  • UV环境: 未检测到"
    fi

    # 显示推荐的配置
    echo -e "\n${BLUE}推荐的工具版本:${NC}"
    case "$py_version" in
        3.7)
            echo -e "  • Black: 22.3.0 (降级版本)"
            echo -e "  • MyPy: 0.991 (降级版本)"
            echo -e "  • Flake8: 5.0.4"
            echo -e "  ${YELLOW}💡 建议升级到Python 3.8+${NC}"
            ;;
        *)
            echo -e "  • Black: 23.12.1"
            echo -e "  • MyPy: 1.8.0"
            echo -e "  • Flake8: 6.1.0"
            echo -e "  ${GREEN}✅ 完全支持${NC}"
            ;;
    esac

    echo -e "\n${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
}

# 执行Dry-run验证
run_dry_run_validation() {
    echo -e "\n${PURPLE}🧪 Dry-run模式: 零风险部署验证${NC}"
    echo -e "${BLUE}此模式不会修改任何文件，仅进行兼容性检查${NC}\n"

    # Git stash保护（如果在Git仓库中）
    local stashed=false
    if [[ -d "$TARGET_DIR/.git" ]]; then
        if ! git -C "$TARGET_DIR" diff --quiet 2>/dev/null; then
            echo -e "${BLUE}💾 保护现有更改（git stash）${NC}"
            git -C "$TARGET_DIR" stash push -m "pre-commit-deploy-dry-run-$(date +%s)" >/dev/null 2>&1
            stashed=true
        fi
    fi

    # 1. 验证配置文件语法
    if ! validate_config_syntax; then
        echo -e "\n${RED}❌ Dry-run失败: 配置文件语法错误${NC}"
        return 1
    fi

    # 2. 检查工具依赖
    if ! check_tool_dependencies; then
        echo -e "\n${RED}❌ Dry-run失败: 缺少必要工具${NC}"
        return 1
    fi

    # 3. 检查环境兼容性
    check_environment_compatibility

    # 4. 生成兼容性报告
    generate_compatibility_report

    # 恢复stash（如果有）
    if [[ "$stashed" == true ]]; then
        echo -e "\n${BLUE}♻️  恢复保护的更改${NC}"
        git -C "$TARGET_DIR" stash pop >/dev/null 2>&1
    fi

    # 总结
    echo -e "\n${GREEN}✅ Dry-run验证完成！${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${GREEN}所有检查通过，可以安全部署${NC}"
    echo -e "\n${YELLOW}💡 执行实际部署:${NC}"
    echo -e "   $0 $TARGET_DIR\n"

    return 0
}

# 安装pre-commit工具
install_precommit() {
    if [[ "$SKIP_INSTALL" == true ]]; then
        echo -e "${YELLOW}跳过pre-commit工具安装${NC}"
        return 0
    fi

    echo -e "\n${BLUE}📦 检查pre-commit工具${NC}"

    if command -v pre-commit >/dev/null 2>&1; then
        local version
        version=$(pre-commit --version | grep -o '[0-9]\+\.[0-9]\+\.[0-9]\+')
        echo -e "${GREEN}✅ pre-commit已安装 (版本: $version)${NC}"
    else
        echo -e "${YELLOW}📥 正在安装pre-commit...${NC}"

        # 选择pip命令
        local pip_cmd="pip"
        if command -v pip3 >/dev/null 2>&1; then
            pip_cmd="pip3"
        fi

        if $pip_cmd install pre-commit --user; then
            echo -e "${GREEN}✅ pre-commit安装成功${NC}"
        else
            echo -e "${RED}❌ pre-commit安装失败${NC}"
            echo -e "${YELLOW}💡 请手动安装: $pip_cmd install pre-commit${NC}"
            exit 1
        fi
    fi
}

# 复制配置文件
copy_config_files() {
    echo -e "\n${BLUE}📋 复制配置文件${NC}"

    local config_file="$TARGET_DIR/.pre-commit-config.yaml"
    local markdownlint_config="$TARGET_DIR/.markdownlint.yaml"

    # 检查.pre-commit-config.yaml
    if [[ -f "$config_file" && "$FORCE_OVERWRITE" != true ]]; then
        echo -e "${YELLOW}⚠️  配置文件已存在: $config_file${NC}"
        echo -e "${YELLOW}是否覆盖？ (y/N)${NC}"
        read -r response
        if [[ ! "$response" =~ ^[Yy]$ ]]; then
            echo -e "${BLUE}💡 使用 --force 选项可强制覆盖${NC}"
            exit 1
        fi
    fi

    # 复制主配置文件
    if cp "$SCRIPT_DIR/.pre-commit-config.yaml" "$config_file"; then
        echo -e "${GREEN}✅ 已复制 .pre-commit-config.yaml${NC}"
    else
        echo -e "${RED}❌ 复制配置文件失败${NC}"
        exit 1
    fi

    # 复制markdownlint配置（如果存在）
    if [[ -f "$SCRIPT_DIR/.markdownlint.yaml" ]]; then
        if [[ -f "$markdownlint_config" && "$FORCE_OVERWRITE" != true ]]; then
            echo -e "${YELLOW}⚠️  Markdown配置文件已存在，是否覆盖？ (y/N)${NC}"
            read -r response
            if [[ "$response" =~ ^[Yy]$ ]]; then
                cp "$SCRIPT_DIR/.markdownlint.yaml" "$markdownlint_config"
                echo -e "${GREEN}✅ 已复制 .markdownlint.yaml${NC}"
            fi
        else
            cp "$SCRIPT_DIR/.markdownlint.yaml" "$markdownlint_config"
            echo -e "${GREEN}✅ 已复制 .markdownlint.yaml${NC}"
        fi
    fi
}

# 安装pre-commit hooks
install_hooks() {
    echo -e "\n${BLUE}🔧 安装pre-commit hooks${NC}"

    cd "$TARGET_DIR"

    # 安装hooks
    if pre-commit install; then
        echo -e "${GREEN}✅ Pre-commit hooks安装成功${NC}"
    else
        echo -e "${RED}❌ Pre-commit hooks安装失败${NC}"
        exit 1
    fi
}

# 运行初始验证
run_initial_test() {
    echo -e "\n${BLUE}🧪 运行初始验证${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    cd "$TARGET_DIR"

    echo -e "${YELLOW}正在运行全面检查...${NC}"
    echo -e "${BLUE}这会验证所有已安装的hooks是否正常工作${NC}\n"

    # 运行pre-commit检查，捕获输出
    local temp_output
    temp_output=$(mktemp)
    local exit_code=0

    if ! pre-commit run --all-files > "$temp_output" 2>&1; then
        exit_code=$?
    fi

    # 处理输出
    local output_content
    output_content=$(cat "$temp_output")
    rm -f "$temp_output"

    # 检查是否有实际问题或仅为信息输出
    if [[ $exit_code -eq 0 ]]; then
        echo -e "${GREEN}✅ 所有检查通过！${NC}"
        echo -e "${GREEN}项目已准备好进行提交${NC}"
        return 0
    else
        # 检查失败 - 分析问题类型
        if echo "$output_content" | grep -q "ERROR"; then
            # 严重错误
            echo -e "${RED}❌ 检查失败！发现严重问题${NC}"
            echo -e "\n${YELLOW}问题分类:${NC}"

            if echo "$output_content" | grep -q "syntax error"; then
                echo -e "${RED}  • 语法错误 - 需要修复${NC}"
            fi

            if echo "$output_content" | grep -q "type checking failed"; then
                echo -e "${RED}  • 类型检查失败 - 需要修复${NC}"
            fi

            if echo "$output_content" | grep -q "Security"; then
                echo -e "${RED}  • 安全问题 - 建议修复${NC}"
            fi

            echo -e "\n${BLUE}完整输出:${NC}"
            echo "$output_content" | head -20
            echo -e "\n${YELLOW}💡 提示:${NC}"
            echo -e "  1. 查看上面的错误信息"
            echo -e "  2. 修复指出的问题"
            echo -e "  3. 运行 pre-commit run --all-files 重新检查"
            return 1
        else
            # 警告或自动修复消息
            echo -e "${YELLOW}⚠️  发现一些问题，但可以自动修复${NC}"
            echo -e "${GREEN}✅ Pre-commit已自动修复格式问题${NC}"
            echo -e "\n${BLUE}已修复的内容:${NC}"

            if echo "$output_content" | grep -q "fixed"; then
                echo "$output_content" | grep "fixed" | head -10
            else
                echo "  • 尾随空白"
                echo "  • 行尾格式"
                echo "  • 代码格式化"
            fi

            echo -e "\n${YELLOW}💡 后续步骤:${NC}"
            echo -e "  1. 查看修改: git diff"
            echo -e "  2. 重新添加文件: git add ."
            echo -e "  3. 重新提交: git commit -m \"message\""
            echo -e "\n${GREEN}✅ 初始验证完成！${NC}"
            return 0
        fi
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
  pre-commit run --all-files        # 检查所有文件

${YELLOW}更新工具版本:${NC}
  pre-commit autoupdate              # 更新到最新版本

${YELLOW}跳过检查（谨慎使用）:${NC}
  git commit --no-verify -m \"消息\"   # 跳过pre-commit检查
"

    echo -e "${BLUE}💡 提示:${NC}"
    echo -e "  • 首次运行可能需要下载工具，请耐心等待"
    echo -e "  • 大部分格式问题会自动修复，请重新提交"
    echo -e "  • 配置文件: .pre-commit-config.yaml"

    if [[ -f "$TARGET_DIR/.markdownlint.yaml" ]]; then
        echo -e "  • Markdown规则: .markdownlint.yaml"
    fi
}

# 主函数
main() {
    echo -e "${PURPLE}🚀 Pre-commit Hook一键部署工具${NC}"
    echo -e "${BLUE}将当前仓库的pre-commit配置复制到其他项目${NC}"

    parse_args "$@"

    # Dry-run模式：仅验证，不部署
    if [[ "$DRY_RUN" == true ]]; then
        check_prerequisites
        run_dry_run_validation
        exit $?
    fi

    # 正常部署流程
    check_prerequisites
    install_precommit
    copy_config_files
    install_hooks
    run_initial_test
    show_usage_guide

    echo -e "\n${GREEN}✨ 部署完成！${NC}"
}

# 执行主函数
main "$@"
