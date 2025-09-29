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

# 显示帮助信息
show_help() {
    cat << EOF
Pre-commit Hook一键部署工具

用法: $0 [选项] [目标目录]

选项:
    -h, --help          显示此帮助信息
    -f, --force         强制覆盖现有配置文件
    -s, --skip-install  跳过pre-commit工具安装

示例:
    $0                       # 在当前目录部署
    $0 /path/to/project      # 在指定目录部署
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

    cd "$TARGET_DIR"

    echo -e "${YELLOW}正在运行快速检查...${NC}"

    # 运行pre-commit检查（允许失败）
    if pre-commit run --all-files >/dev/null 2>&1; then
        echo -e "${GREEN}✅ 所有检查通过！${NC}"
    else
        echo -e "${YELLOW}⚠️  发现一些问题，这是正常的${NC}"
        echo -e "${BLUE}💡 Pre-commit会在提交时自动修复大部分问题${NC}"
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

    check_prerequisites
    install_precommit
    copy_config_files
    install_hooks
    # mask run_initial_test temporarily
    # run_initial_test
    show_usage_guide

    echo -e "\n${GREEN}✨ 部署完成！${NC}"
}

# 执行主函数
main "$@"
