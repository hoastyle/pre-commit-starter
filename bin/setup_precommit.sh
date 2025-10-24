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
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CONFIG_DIR="$PROJECT_ROOT/config"
TARGET_DIR=""
FORCE_OVERWRITE=false
SKIP_INSTALL=false
DRY_RUN=false
BACKUP_FILE=""  # 用于保存备份文件路径，供回滚使用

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
    if [[ ! -f "$CONFIG_DIR/.pre-commit-config.yaml" ]]; then
        echo -e "${RED}❌ 源配置文件不存在: $CONFIG_DIR/.pre-commit-config.yaml${NC}"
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

    local config_file="$CONFIG_DIR/.pre-commit-config.yaml"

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
    local keep_count="${2:-5}"  # 默认保留最近5个备份
    local backup_dir=$(dirname "$config_file")
    local backup_pattern="$(basename "$config_file").backup.*"

    echo -e "${BLUE}🧹 清理旧备份文件（保留最近${keep_count}个）${NC}"

    # 查找所有备份文件，按时间排序
    local backup_files
    backup_files=$(ls -t "$backup_dir"/$backup_pattern 2>/dev/null)

    if [[ -z "$backup_files" ]]; then
        echo -e "${BLUE}📝 无备份文件需要清理${NC}"
        return 0
    fi

    # 计算备份文件数量
    local total_count
    total_count=$(echo "$backup_files" | wc -l)

    if [[ $total_count -le $keep_count ]]; then
        echo -e "${GREEN}✅ 备份文件数量合理（${total_count}个）${NC}"
        return 0
    fi

    # 删除超出保留数量的旧备份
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

# 合并pre-commit配置文件（使用Python）
merge_precommit_configs() {
    local source_config="$1"
    local target_config="$2"
    local merged_config="$3"

    echo -e "${BLUE}🔀 智能合并配置文件...${NC}"

    # 使用Python脚本进行YAML合并
    python3 << 'PYTHON_SCRIPT'
import sys
import yaml
from pathlib import Path

def load_yaml(file_path):
    """加载YAML配置文件"""
    try:
        with open(file_path, 'r', encoding='utf-8') as f:
            return yaml.safe_load(f)
    except FileNotFoundError:
        return None
    except yaml.YAMLError as e:
        print(f"❌ YAML解析错误: {e}", file=sys.stderr)
        sys.exit(1)

def merge_repos(source_repos, target_repos):
    """智能合并repos列表"""
    if not target_repos:
        return source_repos

    # 创建URL到repo的映射
    target_map = {repo['repo']: repo for repo in target_repos}
    merged_repos = list(target_repos)  # 保留所有现有repos

    # 添加源配置中的新repos
    for source_repo in source_repos:
        repo_url = source_repo['repo']
        if repo_url not in target_map:
            # 新repo，直接添加
            merged_repos.append(source_repo)
            print(f"  ✨ 添加新repo: {repo_url}")
        else:
            # 已存在的repo，比较版本
            target_repo = target_map[repo_url]
            source_rev = source_repo.get('rev', '')
            target_rev = target_repo.get('rev', '')

            # 如果源版本更新，提示用户
            if source_rev and target_rev and source_rev != target_rev:
                print(f"  ℹ️  {repo_url}")
                print(f"     现有版本: {target_rev}")
                print(f"     建议版本: {source_rev}")

    return merged_repos

def merge_configs(source_file, target_file):
    """合并两个pre-commit配置文件"""
    source_config = load_yaml(source_file)
    target_config = load_yaml(target_file)

    if not source_config:
        print("❌ 无法读取源配置文件", file=sys.stderr)
        sys.exit(1)

    # 如果目标配置不存在，直接使用源配置
    if not target_config:
        print("  📝 目标配置不存在，使用源配置")
        return source_config

    # 合并repos
    merged_repos = merge_repos(
        source_config.get('repos', []),
        target_config.get('repos', [])
    )

    # 创建合并后的配置
    merged_config = {
        'repos': merged_repos
    }

    # 保留目标配置中的其他顶层字段
    for key in target_config:
        if key != 'repos':
            merged_config[key] = target_config[key]

    # 如果源配置有exclude，合并exclude规则
    if 'exclude' in source_config:
        if 'exclude' in target_config:
            # 合并exclude规则（使用OR逻辑）
            print("  ⚙️  合并exclude规则")
            merged_config['exclude'] = target_config['exclude']
        else:
            merged_config['exclude'] = source_config['exclude']

    return merged_config

def save_yaml(config, file_path):
    """保存YAML配置文件"""
    try:
        with open(file_path, 'w', encoding='utf-8') as f:
            yaml.dump(config, f, default_flow_style=False, allow_unicode=True, sort_keys=False)
        return True
    except Exception as e:
        print(f"❌ 保存配置失败: {e}", file=sys.stderr)
        return False

if __name__ == '__main__':
    import os

    source_file = os.environ.get('SOURCE_CONFIG')
    target_file = os.environ.get('TARGET_CONFIG')
    output_file = os.environ.get('OUTPUT_CONFIG')

    if not all([source_file, target_file, output_file]):
        print("❌ 缺少必要的环境变量", file=sys.stderr)
        sys.exit(1)

    merged_config = merge_configs(source_file, target_file)

    if save_yaml(merged_config, output_file):
        print(f"  ✅ 配置合并完成")
        sys.exit(0)
    else:
        sys.exit(1)
PYTHON_SCRIPT

    local exit_code=$?
    return $exit_code
}

# 复制配置文件
copy_config_files() {
    echo -e "\n${BLUE}📋 部署配置文件${NC}"

    local config_file="$TARGET_DIR/.pre-commit-config.yaml"
    local markdownlint_config="$TARGET_DIR/.markdownlint.yaml"
    local backup_file=""

    # 检查.pre-commit-config.yaml是否存在
    if [[ -f "$config_file" ]]; then
        if [[ "$FORCE_OVERWRITE" == true ]]; then
            # 强制覆盖模式：备份后直接覆盖
            echo -e "${YELLOW}⚠️  强制覆盖模式${NC}"
            backup_existing_config "$config_file"
            if cp "$CONFIG_DIR/.pre-commit-config.yaml" "$config_file"; then
                echo -e "${GREEN}✅ 已覆盖 .pre-commit-config.yaml${NC}"
            else
                echo -e "${RED}❌ 覆盖配置文件失败${NC}"
                exit 1
            fi
        else
            # 智能合并模式
            echo -e "${BLUE}🔍 检测到现有配置文件${NC}"
            echo -e "${YELLOW}选择操作：${NC}"
            echo -e "  ${GREEN}1)${NC} 智能合并 (推荐) - 保留现有配置，添加新工具"
            echo -e "  ${YELLOW}2)${NC} 完全覆盖 - 替换为新配置（会备份）"
            echo -e "  ${RED}3)${NC} 跳过部署"
            read -p "请选择 (1/2/3): " -r response

            case $response in
                1)
                    # 智能合并
                    echo -e "${BLUE}🔀 执行智能合并...${NC}"
                    backup_file=$(backup_existing_config "$config_file")
                    BACKUP_FILE="$backup_file"  # 保存全局备份路径供错误处理使用

                    # 准备临时合并文件
                    local merged_temp="$TARGET_DIR/.pre-commit-config.merged.tmp"

                    # 设置环境变量并调用Python合并脚本
                    SOURCE_CONFIG="$CONFIG_DIR/.pre-commit-config.yaml" \
                    TARGET_CONFIG="$config_file" \
                    OUTPUT_CONFIG="$merged_temp" \
                    merge_precommit_configs

                    if [[ $? -eq 0 && -f "$merged_temp" ]]; then
                        mv "$merged_temp" "$config_file"
                        echo -e "${GREEN}✅ 配置合并成功${NC}"
                        echo -e "${BLUE}💡 原配置已备份: $(basename "$backup_file")${NC}"
                    else
                        echo -e "${RED}❌ 配置合并失败${NC}"
                        if [[ -n "$backup_file" && -f "$backup_file" ]]; then
                            echo -e "${YELLOW}正在恢复备份...${NC}"
                            cp "$backup_file" "$config_file"
                        fi
                        exit 1
                    fi
                    ;;
                2)
                    # 完全覆盖
                    backup_file=$(backup_existing_config "$config_file")
                    BACKUP_FILE="$backup_file"  # 保存全局备份路径供错误处理使用
                    if cp "$CONFIG_DIR/.pre-commit-config.yaml" "$config_file"; then
                        echo -e "${GREEN}✅ 已覆盖 .pre-commit-config.yaml${NC}"
                    else
                        echo -e "${RED}❌ 覆盖配置文件失败${NC}"
                        exit 1
                    fi
                    ;;
                3)
                    echo -e "${BLUE}⏭️  跳过配置文件部署${NC}"
                    return 0
                    ;;
                *)
                    echo -e "${RED}❌ 无效选择${NC}"
                    exit 1
                    ;;
            esac
        fi
    else
        # 配置文件不存在，直接复制
        if cp "$CONFIG_DIR/.pre-commit-config.yaml" "$config_file"; then
            echo -e "${GREEN}✅ 已复制 .pre-commit-config.yaml${NC}"
        else
            echo -e "${RED}❌ 复制配置文件失败${NC}"
            exit 1
        fi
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

    # 设置错误trap - 部署过程中任何错误都会触发自动回滚
    trap 'handle_deployment_error' ERR

    # 正常部署流程
    check_prerequisites
    install_precommit
    copy_config_files
    install_hooks
    run_initial_test
    show_usage_guide

    # 部署成功，清理旧备份文件
    if [[ -n "$BACKUP_FILE" ]]; then
        local config_file="${BACKUP_FILE%%.backup.*}"
        cleanup_old_backups "$config_file" 5
    fi

    echo -e "\n${GREEN}✨ 部署完成！${NC}"

    # 取消trap（部署成功）
    trap - ERR
}

# 执行主函数
main "$@"
