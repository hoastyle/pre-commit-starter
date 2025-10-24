#!/bin/bash
# 回滚机制测试脚本
# 测试部署失败时的自动回滚功能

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
TEST_DIR="$PROJECT_ROOT/tests"

# 测试配置
TEST_ROOT="/tmp/precommit_rollback_test_$$"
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
        rm -rf "$TEST_ROOT"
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
        log_error "✗ $test_name"
        TEST_RESULTS+=("FAIL: $test_name - $details")
    fi
}

# 创建测试环境
create_test_environment() {
    local test_name="$1"
    local test_dir="$TEST_ROOT/$test_name"

    mkdir -p "$test_dir"
    cd "$test_dir"

    # 初始化Git仓库
    git init >/dev/null 2>&1
    git config user.name "Test User"
    git config user.email "test@example.com"

    # 创建一些测试文件
    echo "# Test Project" > README.md
    echo "print('Hello, World!')" > test.py

    git add .
    git commit -m "Initial commit" >/dev/null 2>&1

    echo "$test_dir"
}

# 创建现有的pre-commit配置
create_existing_config() {
    local config_content="$1"
    cat > .pre-commit-config.yaml << EOF
# Existing Pre-commit Configuration
repos:
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v4.4.0
    hooks:
      - id: trailing-whitespace
      - id: end-of-file-fixer
$config_content
EOF
}

# 创建错误的配置文件
create_broken_config() {
    cat > .pre-commit-config.yaml << 'EOF'
# Broken YAML Configuration
repos:
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v4.4.0
    hooks:
      - id: trailing-whitespace
    invalid_yaml: [
        unclosed bracket
EOF
}

# 测试1: 配置错误时的回滚
test_config_error_rollback() {
    log_test "测试1: 配置错误时的自动回滚"

    local test_dir
    test_dir=$(create_test_environment "config_error")

    # 创建现有配置
    create_existing_config ""
    local original_config
    original_config=$(cat .pre-commit-config.yaml)

    # 修改当前项目配置为破坏的配置（会导致部署失败）
    cd "$PROJECT_ROOT"
    # 备份原始配置
    cp .pre-commit-config.yaml .pre-commit-config.yaml.test_backup

    # 创建破坏的配置
    cat > .pre-commit-config.yaml << 'EOF'
# Broken source configuration that should fail
repos:
  - repo: https://github.com/example/nonexistent-repo
    rev: v1.0.0
    hooks:
      - id: fake-hook
  invalid_yaml: [
EOF

    # 运行部署脚本（应该失败并回滚）
    cd "$test_dir"
    if "$BIN_DIR/setup_precommit.sh" 2>/dev/null; then
        record_test_result "配置错误回滚" "FAIL" "部署应该失败但却成功了"
        return 1
    fi

    # 检查原配置是否被恢复
    local current_config
    current_config=$(cat .pre-commit-config.yaml 2>/dev/null || echo "")

    if [[ "$current_config" == "$original_config" ]]; then
        record_test_result "配置错误回滚" "PASS" ""
        # 恢复项目配置
        cd "$PROJECT_ROOT"
        mv .pre-commit-config.yaml.test_backup .pre-commit-config.yaml
        return 0
    else
        record_test_result "配置错误回滚" "FAIL" "配置未被正确恢复"
        # 恢复项目配置
        cd "$PROJECT_ROOT"
        mv .pre-commit-config.yaml.test_backup .pre-commit-config.yaml
        return 1
    fi
}

# 测试2: 备份文件创建和管理
test_backup_file_management() {
    log_test "测试2: 备份文件创建和管理"

    local test_dir
    test_dir=$(create_test_environment "backup_management")

    # 创建现有配置
    create_existing_config ""

    # 运行部署（应该成功）
    cd "$test_dir"
    if ! "$BIN_DIR/setup_precommit.sh" >/dev/null 2>&1; then
        record_test_result "备份文件管理" "FAIL" "部署失败"
        return 1
    fi

    # 检查备份文件是否被创建
    local backup_files
    backup_files=$(ls .pre-commit-config.yaml.backup.* 2>/dev/null || true)

    if [[ -n "$backup_files" ]]; then
        record_test_result "备份文件管理" "PASS" ""
        return 0
    else
        record_test_result "备份文件管理" "FAIL" "备份文件未创建"
        return 1
    fi
}

# 测试3: 手动中断时的回滚
test_manual_interrupt_rollback() {
    log_test "测试3: 手动中断时的回滚"

    local test_dir
    test_dir=$(create_test_environment "manual_interrupt")

    # 创建现有配置
    create_existing_config ""
    local original_config
    original_config=$(cat .pre-commit-config.yaml)

    # 创建测试配置
    mkdir -p temp_config
    cat > temp_config/.pre-commit-config.yaml << 'EOF'
repos:
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v4.5.0
    hooks:
      - id: trailing-whitespace
EOF

    # 在后台启动部署脚本
    cd "$test_dir"
    "$BIN_DIR/setup_precommit.sh" temp_config &
    local deploy_pid=$!

    # 等待备份文件创建
    sleep 2

    # 手动终止进程
    kill $deploy_pid 2>/dev/null || true
    wait $deploy_pid 2>/dev/null || true

    # 检查是否触发了回滚
    local current_config
    current_config=$(cat .pre-commit-config.yaml 2>/dev/null || echo "")

    if [[ "$current_config" == "$original_config" ]]; then
        record_test_result "手动中断回滚" "PASS" ""
        return 0
    else
        record_test_result "手动中断回滚" "FAIL" "配置未被恢复"
        return 1
    fi
}

# 测试4: 多次部署的备份管理
test_multiple_deployments_backup() {
    log_test "测试4: 多次部署的备份管理"

    local test_dir
    test_dir=$(create_test_environment "multiple_deployments")

    # 创建现有配置
    create_existing_config ""

    # 第一次部署
    mkdir -p temp_config1
    cat > temp_config1/.pre-commit-config.yaml << 'EOF'
repos:
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v4.5.0
    hooks:
      - id: trailing-whitespace
EOF

    cd "$test_dir"
    "$BIN_DIR/setup_precommit.sh" temp_config1 >/dev/null 2>&1

    # 第二次部署
    mkdir -p temp_config2
    cat > temp_config2/.pre-commit-config.yaml << 'EOF'
repos:
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v4.5.0
    hooks:
      - id: end-of-file-fixer
EOF

    "$BIN_DIR/setup_precommit.sh" temp_config2 >/dev/null 2>&1

    # 第三次部署
    mkdir -p temp_config3
    cat > temp_config3/.pre-commit-config.yaml << 'EOF'
repos:
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v4.5.0
    hooks:
      - id: check-yaml
EOF

    "$BIN_DIR/setup_precommit.sh" temp_config3 >/dev/null 2>&1

    # 检查备份文件数量
    local backup_count
    backup_count=$(ls .pre-commit-config.yaml.backup.* 2>/dev/null | wc -l)

    if [[ $backup_count -ge 2 ]]; then
        record_test_result "多次部署备份管理" "PASS" "找到${backup_count}个备份文件"
        return 0
    else
        record_test_result "多次部署备份管理" "FAIL" "备份文件数量不足: ${backup_count}"
        return 1
    fi
}

# 测试5: UV环境下的回滚机制
test_uv_environment_rollback() {
    log_test "测试5: UV环境下的回滚机制"

    local test_dir
    test_dir=$(create_test_environment "uv_rollback")

    # 创建UV环境标识文件
    mkdir -p .venv
    echo "uv" > .venv/pyvenv.cfg 2>/dev/null || touch .venv/pyvenv.cfg

    # 创建pyproject.toml
    cat > pyproject.toml << 'EOF'
[project]
name = "test-project"
version = "0.1.0"
dependencies = []

[tool.uv]
dev-dependencies = [
    "pre-commit>=3.0.0",
]
EOF

    # 创建现有配置
    create_existing_config ""
    local original_config
    original_config=$(cat .pre-commit-config.yaml)

    # 创建破坏的UV配置
    mkdir -p temp_config
    cat > temp_config/.pre-commit-config.yaml << 'EOF'
repos:
  - repo: https://github.com/example/nonexistent-repo
    rev: v1.0.0
    hooks:
      - id: fake-hook
EOF

    # 使用智能脚本部署（应该失败并回滚）
    cd "$test_dir"
    if "$BIN_DIR/setup_precommit_smart.sh" temp_config 2>/dev/null; then
        record_test_result "UV环境回滚" "FAIL" "部署应该失败但却成功了"
        return 1
    fi

    # 检查配置是否被恢复
    local current_config
    current_config=$(cat .pre-commit-config.yaml 2>/dev/null || echo "")

    if [[ "$current_config" == "$original_config" ]]; then
        record_test_result "UV环境回滚" "PASS" ""
        return 0
    else
        record_test_result "UV环境回滚" "FAIL" "配置未被正确恢复"
        return 1
    fi
}

# 测试6: Dry-run模式下的回滚测试
test_dryrun_rollback_behavior() {
    log_test "测试6: Dry-run模式下的回滚行为"

    local test_dir
    test_dir=$(create_test_environment "dryrun_rollback")

    # 创建现有配置
    create_existing_config ""
    local original_config
    original_config=$(cat .pre-commit-config.yaml)

    # 创建配置
    mkdir -p temp_config
    cat > temp_config/.pre-commit-config.yaml << 'EOF'
repos:
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v4.5.0
    hooks:
      - id: trailing-whitespace
EOF

    # Dry-run模式运行
    cd "$test_dir"
    if ! "$BIN_DIR/setup_precommit.sh" --dry-run temp_config >/dev/null 2>&1; then
        record_test_result "Dry-run回滚行为" "FAIL" "Dry-run执行失败"
        return 1
    fi

    # 检查配置未被修改
    local current_config
    current_config=$(cat .pre-commit-config.yaml 2>/dev/null || echo "")

    if [[ "$current_config" == "$original_config" ]]; then
        record_test_result "Dry-run回滚行为" "PASS" ""
        return 0
    else
        record_test_result "Dry-run回滚行为" "FAIL" "配置被意外修改"
        return 1
    fi
}

# 测试7: 配置合并失败时的回滚
test_config_merge_rollback() {
    log_test "测试7: 配置合并失败时的回滚"

    local test_dir
    test_dir=$(create_test_environment "config_merge_rollback")

    # 创建复杂的现有配置
    create_existing_config "
  - repo: https://github.com/psf/black
    rev: 23.1.0
    hooks:
      - id: black"

    local original_config
    original_config=$(cat .pre-commit-config.yaml)

    # 创建会导致合并失败的配置
    mkdir -p temp_config
    cat > temp_config/.pre-commit-config.yaml << 'EOF'
repos:
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: invalid-version-that-does-not-exist
    hooks:
      - id: trailing-whitespace
EOF

    # 运行部署（应该失败并回滚）
    cd "$test_dir"
    if "$BIN_DIR/setup_precommit.sh" temp_config >/dev/null 2>&1; then
        record_test_result "配置合并回滚" "FAIL" "部署应该失败但却成功了"
        return 1
    fi

    # 检查配置是否被恢复
    local current_config
    current_config=$(cat .pre-commit-config.yaml 2>/dev/null || echo "")

    if [[ "$current_config" == "$original_config" ]]; then
        record_test_result "配置合并回滚" "PASS" ""
        return 0
    else
        record_test_result "配置合并回滚" "FAIL" "配置未被正确恢复"
        return 1
    fi
}

# 测试8: 备份清理功能
test_backup_cleanup() {
    log_test "测试8: 备份清理功能"

    local test_dir
    test_dir=$(create_test_environment "backup_cleanup")

    # 创建现有配置
    create_existing_config ""

    # 创建多个备份文件（模拟超出限制）
    touch .pre-commit-config.yaml.backup.001
    touch .pre-commit-config.yaml.backup.002
    touch .pre-commit-config.yaml.backup.003
    touch .pre-commit-config.yaml.backup.004
    touch .pre-commit-config.yaml.backup.005
    touch .pre-commit-config.yaml.backup.006
    touch .pre-commit-config.yaml.backup.007

    # 创建测试配置
    mkdir -p temp_config
    cat > temp_config/.pre-commit-config.yaml << 'EOF'
repos:
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v4.5.0
    hooks:
      - id: trailing-whitespace
EOF

    # 运行部署（应该触发清理）
    cd "$test_dir"
    if ! "$BIN_DIR/setup_precommit.sh" temp_config >/dev/null 2>&1; then
        record_test_result "备份清理功能" "FAIL" "部署失败"
        return 1
    fi

    # 检查备份文件数量（应该保留最近5个）
    local backup_count
    backup_count=$(ls .pre-commit-config.yaml.backup.* 2>/dev/null | wc -l)

    if [[ $backup_count -le 5 ]]; then
        record_test_result "备份清理功能" "PASS" "清理后保留${backup_count}个备份"
        return 0
    else
        record_test_result "备份清理功能" "FAIL" "备份文件过多: ${backup_count}"
        return 1
    fi
}

# 运行所有测试
run_all_tests() {
    log_info "开始回滚机制测试..."
    echo -e "${CYAN}================================================${NC}"

    # 检查脚本文件是否存在
    if [[ ! -f "$BIN_DIR/setup_precommit.sh" ]]; then
        log_error "找不到部署脚本: $BIN_DIR/setup_precommit.sh"
        exit 1
    fi

    if [[ ! -f "$BIN_DIR/setup_precommit_smart.sh" ]]; then
        log_warning "找不到智能部署脚本，跳过UV相关测试"
    fi

    # 运行测试
    test_config_error_rollback
    test_backup_file_management
    test_manual_interrupt_rollback
    test_multiple_deployments_backup
    test_uv_environment_rollback
    test_dryrun_rollback_behavior
    test_config_merge_rollback
    test_backup_cleanup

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
        echo -e "\n${GREEN}🎉 所有测试通过！回滚机制工作正常。${NC}"
        return 0
    else
        echo -e "\n${RED}❌ 有 $FAILED_TESTS 个测试失败，需要检查回滚机制。${NC}"
        return 1
    fi
}

# 显示帮助信息
show_help() {
    cat << EOF
回滚机制测试脚本

用法: $0 [选项]

选项:
  -h, --help     显示帮助信息
  -v, --verbose  详细输出模式
  -k, --keep     保留测试文件（不自动清理）
  -t, --test     运行指定测试

测试场景:
  1. 配置错误时的自动回滚
  2. 备份文件创建和管理
  3. 手动中断时的回滚
  4. 多次部署的备份管理
  5. UV环境下的回滚机制
  6. Dry-run模式下的回滚行为
  7. 配置合并失败时的回滚
  8. 备份清理功能

示例:
  $0                    # 运行所有测试
  $0 -v                 # 详细模式运行
  $0 -k                 # 保留测试文件
  $0 -t config_error    # 只运行配置错误测试

EOF
}

# 主函数
main() {
    local verbose=false
    local specific_test=""

    # 解析命令行参数
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                exit 0
                ;;
            -v|--verbose)
                verbose=true
                shift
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
                show_help
                exit 1
                ;;
        esac
    done

    # 设置详细输出
    if [[ "$verbose" == true ]]; then
        set -x
    fi

    # 创建测试根目录
    mkdir -p "$TEST_ROOT"

    # 运行测试
    if [[ -n "$specific_test" ]]; then
        case "$specific_test" in
            config_error)
                test_config_error_rollback
                ;;
            backup_management)
                test_backup_file_management
                ;;
            manual_interrupt)
                test_manual_interrupt_rollback
                ;;
            multiple_deployments)
                test_multiple_deployments_backup
                ;;
            uv_rollback)
                test_uv_environment_rollback
                ;;
            dryrun_rollback)
                test_dryrun_rollback_behavior
                ;;
            config_merge)
                test_config_merge_rollback
                ;;
            backup_cleanup)
                test_backup_cleanup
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