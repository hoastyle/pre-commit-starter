#!/bin/bash
# UV Native Hooks测试脚本
# 验证git commit/push等操作默认调用UV环境的功能

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m'

# 测试统计
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0
TEST_RESULTS=()

# 项目路径
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
BIN_DIR="$PROJECT_ROOT/bin"

# 测试配置
TEST_ROOT="/tmp/test_uv_hooks_$$"
CLEANUP_ON_EXIT=true

# 日志函数
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_test() {
    echo -e "${PURPLE}[TEST]${NC} $1"
}

# 清理函数
cleanup_test_env() {
    if [[ "$CLEANUP_ON_EXIT" == true ]]; then
        log_info "清理测试环境: $TEST_ROOT"
        rm -rf "$TEST_ROOT" 2>/dev/null || true
    fi
}

# 设置退出时清理
trap cleanup_test_env EXIT

# 测试结果记录
record_test_result() {
    local test_name="$1"
    local result="$2"
    local details="$3"

    TOTAL_TESTS=$((TOTAL_TESTS + 1))

    if [[ "$result" == "PASS" ]]; then
        PASSED_TESTS=$((PASSED_TESTS + 1))
        log_success "✓ $test_name"
        TEST_RESULTS+=("PASS: $test_name")
    else
        FAILED_TESTS=$((FAILED_TESTS + 1))
        log_error "✗ $test_name - $details"
        TEST_RESULTS+=("FAIL: $test_name - $details")
    fi
}

# 创建测试项目
create_test_project() {
    local test_name="$1"
    local test_dir="$TEST_ROOT/$test_name"

    mkdir -p "$test_dir"
    cd "$test_dir"

    # 初始化Git仓库
    git init >/dev/null 2>&1
    git config user.name "Test User"
    git config user.email "test@example.com"

    # 创建基本项目文件
    cat > README.md << 'EOF'
# UV Native Hooks Test Project
This project tests UV Native Git Hooks functionality.
EOF

    # 创建有格式问题的Python文件
    cat > test_format.py << 'EOF'
import sys
def hello_world(   name:str)->str:
    print(f"Hello {name}!")
    return name

if __name__=="__main__":
    hello_world("World")

EOF

    git add .
    git commit -m "Initial commit" >/dev/null 2>&1

    echo "$test_dir"
}

# 测试1: UV Native Hooks安装
test_uv_native_hooks_installation() {
    log_test "测试1: UV Native Hooks安装"

    local test_dir
    test_dir=$(create_test_project "hooks_installation")

    # 运行UV Native Hooks安装
    cd "$test_dir"
    if "$BIN_DIR/setup_uv_native_hooks.sh" >/dev/null 2>&1; then
        # 检查hooks文件是否存在
        if [[ -f "$test_dir/.git/hooks/pre-commit" ]] && [[ -f "$test_dir/.git/hooks/pre-commit.uv-wrapper" ]]; then
            record_test_result "UV Native Hooks安装" "PASS" "hooks文件已创建"
            return 0
        fi
    fi

    record_test_result "UV Native Hooks安装" "FAIL" "hooks安装失败"
    return 1
}

# 测试2: Git Commit自动调用UV环境
test_git_commit_uv_integration() {
    log_test "测试2: Git Commit自动调用UV环境"

    local test_dir
    test_dir=$(create_test_project "git_commit_uv")

    # 安装UV Native Hooks
    cd "$test_dir"
    if ! "$BIN_DIR/setup_uv_native_hooks.sh" >/dev/null 2>&1; then
        record_test_result "Git Commit UV集成" "FAIL" "UV Native Hooks安装失败"
        return 1
    fi

    # 修改文件触发commit
    echo "print('test')" >> "$test_dir/test_format.py"
    git add test_format.py

    # 模拟commit操作（不实际提交，只测试hook调用）
    # 这里我们检查hook文件内容，看是否正确配置了UV调用
    if grep -q "uv run pre-commit" "$test_dir/.git/hooks/pre-commit.uv-wrapper" 2>/dev/null; then
        record_test_result "Git Commit UV集成" "PASS" "hook正确配置UV调用"
        return 0
    fi

    record_test_result "Git Commit UV集成" "FAIL" "hook未正确配置UV调用"
    return 1
}

# 测试3: Hook包装器功能
test_hook_wrapper_functionality() {
    log_test "测试3: Hook包装器功能"

    local test_dir
    test_dir=$(create_test_project "hook_wrapper")

    # 安装UV Native Hooks
    cd "$test_dir"
    "$BIN_DIR/setup_uv_native_hooks.sh" >/dev/null 2>&1

    # 检查包装器脚本内容
    local wrapper_file="$test_dir/.git/hooks/pre-commit.uv-wrapper"
    if [[ -f "$wrapper_file" ]]; then
        # 检查关键功能
        if grep -q "uv run pre-commit" "$wrapper_file" && \
           grep -q "检查UV可用性" "$wrapper_file" && \
           grep -q "pyproject.toml" "$wrapper_file"; then
            record_test_result "Hook包装器功能" "PASS" "包装器功能完整"
            return 0
        fi
    fi

    record_test_result "Hook包装器功能" "FAIL" "包装器功能不完整"
    return 1
}

# 测试4: 备份和恢复功能
test_backup_restore_functionality() {
    log_test "测试4: 备份和恢复功能"

    local test_dir
    test_dir=$(create_test_project "backup_restore")

    # 先创建一个现有的hook
    cd "$test_dir"
    cat > .git/hooks/pre-commit << 'EOF'
#!/bin/bash
echo "Original pre-commit hook"
EOF
    chmod +x .git/hooks/pre-commit

    # 安装UV Native Hooks
    echo "1" | "$BIN_DIR/setup_uv_native_hooks.sh" >/dev/null 2>&1

    # 检查备份文件是否存在
    local backup_files
    backup_files=$(ls .git/hooks/pre-commit.backup.* 2>/dev/null || true)

    if [[ -n "$backup_files" ]]; then
        record_test_result "备份和恢复功能" "PASS" "备份文件已创建"
        return 0
    fi

    record_test_result "备份和恢复功能" "FAIL" "备份文件未创建"
    return 1
}

# 测试5: 多种Hook类型支持
test_multiple_hook_types() {
    log_test "测试5: 多种Hook类型支持"

    local test_dir
    test_dir=$(create_test_project "multiple_hooks")

    # 安装UV Native Hooks
    cd "$test_dir"
    "$BIN_DIR/setup_uv_native_hooks.sh" >/dev/null 2>&1

    # 检查多种hook类型
    local hooks=("pre-commit" "pre-push" "commit-msg")
    local all_found=true

    for hook in "${hooks[@]}"; do
        if [[ ! -f "$test_dir/.git/hooks/$hook" ]] || [[ ! -f "$test_dir/.git/hooks/$hook.uv-wrapper" ]]; then
            all_found=false
            break
        fi
    done

    if [[ "$all_found" == true ]]; then
        record_test_result "多种Hook类型支持" "PASS" "所有hook类型已安装"
        return 0
    fi

    record_test_result "多种Hook类型支持" "FAIL" "部分hook类型缺失"
    return 1
}

# 测试6: 帮助信息显示
test_help_information() {
    log_test "测试6: 帮助信息显示"

    local help_output
    help_output=$("$BIN_DIR/setup_uv_native_hooks.sh" --help 2>&1)

    if echo "$help_output" | grep -q "UV Native Git Hooks安装工具"; then
        if echo "$help_output" | grep -q "让git commit/push等操作默认调用UV环境"; then
            record_test_result "帮助信息显示" "PASS" "帮助信息完整"
            return 0
        fi
    fi

    record_test_result "帮助信息显示" "FAIL" "帮助信息不完整"
    return 1
}

# 测试7: 强制重新安装功能
test_force_reinstall() {
    log_test "测试7: 强制重新安装功能"

    local test_dir
    test_dir=$(create_test_project "force_reinstall")

    # 首次安装
    cd "$test_dir"
    "$BIN_DIR/setup_uv_native_hooks.sh" >/dev/null 2>&1

    # 获取原始hook修改时间
    local original_mtime
    original_mtime=$(stat -c %Y .git/hooks/pre-commit 2>/dev/null || echo "0")

    # 等待一秒确保时间戳不同
    sleep 1

    # 强制重新安装
    if "$BIN_DIR/setup_uv_native_hooks.sh" --force >/dev/null 2>&1; then
        # 检查hook是否被更新
        local new_mtime
        new_mtime=$(stat -c %Y .git/hooks/pre-commit 2>/dev/null || echo "0")

        if [[ "$new_mtime" -gt "$original_mtime" ]]; then
            record_test_result "强制重新安装功能" "PASS" "hooks已强制更新"
            return 0
        fi
    fi

    record_test_result "强制重新安装功能" "FAIL" "强制重新安装失败"
    return 1
}

# 测试8: 卸载功能
test_uninstall_functionality() {
    log_test "测试8: 卸载功能"

    local test_dir
    test_dir=$(create_test_project "uninstall")

    # 安装hooks
    cd "$test_dir"
    "$BIN_DIR/setup_uv_native_hooks.sh" >/dev/null 2>&1

    # 检查hooks已安装
    if [[ ! -f ".git/hooks/pre-commit" ]]; then
        record_test_result "卸载功能" "FAIL" "hooks安装失败"
        return 1
    fi

    # 卸载hooks
    if "$BIN_DIR/setup_uv_native_hooks.sh" --uninstall >/dev/null 2>&1; then
        # 检查UV包装器是否被删除
        if [[ ! -f ".git/hooks/pre-commit.uv-wrapper" ]]; then
            record_test_result "卸载功能" "PASS" "UV包装器已删除"
            return 0
        fi
    fi

    record_test_result "卸载功能" "FAIL" "卸载功能失败"
    return 1
}

# 运行所有测试
run_all_tests() {
    log_info "开始UV Native Hooks测试..."
    echo -e "${CYAN}================================================${NC}"

    # 检查脚本文件是否存在
    if [[ ! -f "$BIN_DIR/setup_uv_native_hooks.sh" ]]; then
        log_error "找不到UV Native Hooks安装脚本: $BIN_DIR/setup_uv_native_hooks.sh"
        exit 1
    fi

    # 检查UV可用性
    if ! command -v uv &> /dev/null; then
        log_warning "UV未安装，部分测试将被跳过"
        echo -e "${YELLOW}💡 安装UV: curl -LsSf https://astral.sh/uv/install.sh | sh${NC}"
    fi

    # 运行测试
    test_uv_native_hooks_installation
    test_git_commit_uv_integration
    test_hook_wrapper_functionality
    test_backup_restore_functionality
    test_multiple_hook_types
    test_help_information
    test_force_reinstall
    test_uninstall_functionality

    # 输出测试结果
    echo -e "${CYAN}================================================${NC}"
    log_info "测试完成！"

    echo -e "\n${BLUE}📊 测试统计:${NC}"
    echo -e "  总测试数: ${YELLOW}$TOTAL_TESTS${NC}"
    echo -e "  通过: ${GREEN}$PASSED_TESTS${NC}"
    echo -e "  失败: ${RED}$FAILED_TESTS${NC}"

    local success_rate=0
    if [[ $TOTAL_TESTS -gt 0 ]]; then
        success_rate=$((PASSED_TESTS * 100 / TOTAL_TESTS))
    fi

    echo -e "  成功率: ${YELLOW}$success_rate%${NC}"

    if [[ $FAILED_TESTS -gt 0 ]]; then
        echo -e "\n${RED}❌ 失败的测试:${NC}"
        for result in "${TEST_RESULTS[@]}"; do
            if [[ "$result" == FAIL* ]]; then
                echo -e "  ${RED}✗${NC} ${result#FAIL: }"
            fi
        done
    fi

    echo -e "\n${BLUE}📋 详细结果:${NC}"
    for result in "${TEST_RESULTS[@]}"; do
        if [[ "$result" == PASS* ]]; then
            echo -e "  ${GREEN}✓${NC} ${result#PASS: }"
        fi
    done

    if [[ $FAILED_TESTS -eq 0 ]]; then
        echo -e "\n${GREEN}🎉 所有测试通过！UV Native Hooks功能正常。${NC}"
        return 0
    else
        echo -e "\n${RED}❌ 有 $FAILED_TESTS 个测试失败，需要检查UV Native Hooks实现。${NC}"
        return 1
    fi
}

# 主函数
main() {
    local specific_test=""

    # 解析命令行参数
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                cat << EOF
UV Native Hooks测试脚本

用法: $0 [选项] [测试名称]

选项:
  -h, --help     显示帮助信息
  -k, --keep     保留测试文件（不自动清理）
  -t, --test     运行指定测试

测试场景:
  1. hooks_installation      - UV Native Hooks安装
  2. git_commit_uv          - Git Commit UV集成
  3. hook_wrapper           - Hook包装器功能
  4. backup_restore          - 备份和恢复功能
  5. multiple_hooks         - 多种Hook类型支持
  6. help_information       - 帮助信息显示
  7. force_reinstall        - 强制重新安装功能
  8. uninstall              - 卸载功能

示例:
  $0                    # 运行所有测试
  $0 -k                 # 保留测试文件
  $0 -t git_commit_uv   # 只测试Git Commit UV集成

EOF
                exit 0
                ;;
            -k|--keep)
                CLEANUP_ON_EXIT=false
                shift
                ;;
            -t|--test)
                specific_test="$2"
                shift 2
                ;;
            *)
                log_error "未知参数: $1"
                exit 1
                ;;
        esac
    done

    # 创建测试根目录
    mkdir -p "$TEST_ROOT"

    # 运行测试
    if [[ -n "$specific_test" ]]; then
        case "$specific_test" in
            hooks_installation)
                test_uv_native_hooks_installation
                ;;
            git_commit_uv)
                test_git_commit_uv_integration
                ;;
            hook_wrapper)
                test_hook_wrapper_functionality
                ;;
            backup_restore)
                test_backup_restore_functionality
                ;;
            multiple_hooks)
                test_multiple_hook_types
                ;;
            help_information)
                test_help_information
                ;;
            force_reinstall)
                test_force_reinstall
                ;;
            uninstall)
                test_uninstall_functionality
                ;;
            *)
                log_error "未知测试: $specific_test"
                exit 1
                ;;
        esac
    else
        run_all_tests
    fi
}

# 如果直接运行脚本
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi