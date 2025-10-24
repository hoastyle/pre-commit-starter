#!/bin/bash
# 简化的回滚机制测试脚本
# 测试setup_precommit.sh的内置回滚功能

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# 测试统计
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

# 项目路径
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
BIN_DIR="$PROJECT_ROOT/bin"

# 日志函数
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_test() {
    echo -e "${YELLOW}[TEST]${NC} $1"
}

# 测试结果记录
record_test_result() {
    local test_name="$1"
    local result="$2"
    local details="$3"

    TOTAL_TESTS=$((TOTAL_TESTS + 1))

    if [[ "$result" == "PASS" ]]; then
        PASSED_TESTS=$((PASSED_TESTS + 1))
        log_success "✓ $test_name"
    else
        FAILED_TESTS=$((FAILED_TESTS + 1))
        log_error "✗ $test_name - $details"
    fi
}

# 创建测试环境
create_test_project() {
    local test_name="$1"
    local test_dir="/tmp/test_rollback_${test_name}_$$"

    mkdir -p "$test_dir"
    cd "$test_dir"

    # 初始化Git仓库
    git init >/dev/null 2>&1
    git config user.name "Test User"
    git config user.email "test@example.com"

    # 创建一些测试文件
    echo "# Test Project" > README.md
    echo "print('Hello, World!')" > test.py
    echo "echo 'test'" > test.sh

    git add .
    git commit -m "Initial commit" >/dev/null 2>&1

    echo "$test_dir"
}

# 测试1: 基本回滚机制
test_basic_rollback() {
    log_test "测试1: 基本回滚机制 - 配置文件错误时自动回滚"

    local test_dir
    test_dir=$(create_test_project "basic")

    # 在测试项目中创建现有的pre-commit配置
    cat > "$test_dir/.pre-commit-config.yaml" << 'EOF'
# Original working config
repos:
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v4.4.0
    hooks:
      - id: trailing-whitespace
      - id: end-of-file-fixer
EOF

    local original_config
    original_config=$(cat "$test_dir/.pre-commit-config.yaml")

    # 备份项目原始配置
    cd "$PROJECT_ROOT"
    cp .pre-commit-config.yaml .pre-commit-config.yaml.test_backup 2>/dev/null || true

    # 创建错误的配置
    cat > "$PROJECT_ROOT/.pre-commit-config.yaml" << 'EOF'
# Broken config that should cause failure
repos:
  - repo: https://github.com/example/nonexistent-repo
    rev: v1.0.0
    hooks:
      - id: fake-hook
EOF

    # 尝试部署到测试项目（应该失败并触发回滚）
    cd "$test_dir"
    if "$BIN_DIR/setup_precommit.sh" >/dev/null 2>&1; then
        record_test_result "基本回滚机制" "FAIL" "部署应该失败但却成功了"
        cd "$PROJECT_ROOT"
        mv .pre-commit-config.yaml.test_backup .pre-commit-config.yaml 2>/dev/null || true
        return 1
    fi

    # 检查配置是否被回滚到原始状态
    local current_config
    current_config=$(cat "$test_dir/.pre-commit-config.yaml" 2>/dev/null || echo "")

    # 恢复项目配置
    cd "$PROJECT_ROOT"
    mv .pre-commit-config.yaml.test_backup .pre-commit-config.yaml 2>/dev/null || true

    if [[ "$current_config" == "$original_config" ]]; then
        record_test_result "基本回滚机制" "PASS" ""
        return 0
    else
        record_test_result "基本回滚机制" "FAIL" "配置未被正确恢复"
        return 1
    fi
}

# 测试2: 备份文件创建
test_backup_creation() {
    log_test "测试2: 备份文件创建功能"

    local test_dir
    test_dir=$(create_test_project "backup")

    # 在测试项目中创建现有的pre-commit配置（与当前项目不同）
    cat > "$test_dir/.pre-commit-config.yaml" << 'EOF'
# Original config - different from current project
repos:
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v4.3.0
    hooks:
      - id: trailing-whitespace
      - id: check-added-large-files
EOF

    local original_config
    original_config=$(cat "$test_dir/.pre-commit-config.yaml")

    # 部署新配置（应该成功并创建备份）
    cd "$test_dir"
    if "$BIN_DIR/setup_precommit.sh" --force >/dev/null 2>&1; then
        # 检查备份文件是否被创建
        local backup_count
        backup_count=$(ls .pre-commit-config.yaml.backup.* 2>/dev/null | wc -l)

        # 检查配置是否被更新
        local current_config
        current_config=$(cat "$test_dir/.pre-commit-config.yaml" 2>/dev/null || echo "")

        if [[ $backup_count -gt 0 && "$current_config" != "$original_config" ]]; then
            record_test_result "备份文件创建" "PASS" "找到${backup_count}个备份文件，配置已更新"
            return 0
        else
            record_test_result "备份文件创建" "FAIL" "备份文件创建或配置更新失败"
            return 1
        fi
    else
        record_test_result "备份文件创建" "FAIL" "部署失败"
        return 1
    fi
}

# 测试3: Dry-run模式不会修改配置
test_dryrun_behavior() {
    log_test "测试3: Dry-run模式不会修改配置"

    local test_dir
    test_dir=$(create_test_project "dryrun")

    # 在测试项目中创建现有的pre-commit配置
    cat > "$test_dir/.pre-commit-config.yaml" << 'EOF'
# Original config that should remain unchanged
repos:
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v4.4.0
    hooks:
      - id: trailing-whitespace
EOF

    local original_config
    original_config=$(cat "$test_dir/.pre-commit-config.yaml")

    # Dry-run模式运行
    cd "$test_dir"
    if "$BIN_DIR/setup_precommit.sh" --dry-run >/dev/null 2>&1; then
        # 检查配置是否未被修改
        local current_config
        current_config=$(cat "$test_dir/.pre-commit-config.yaml" 2>/dev/null || echo "")

        if [[ "$current_config" == "$original_config" ]]; then
            record_test_result "Dry-run行为" "PASS" ""
            return 0
        else
            record_test_result "Dry-run行为" "FAIL" "配置被意外修改"
            return 1
        fi
    else
        record_test_result "Dry-run行为" "FAIL" "Dry-run执行失败"
        return 1
    fi
}

# 运行所有测试
run_all_tests() {
    log_info "开始回滚机制简化测试..."
    echo -e "${YELLOW}================================================${NC}"

    # 检查脚本文件是否存在
    if [[ ! -f "$BIN_DIR/setup_precommit.sh" ]]; then
        log_error "找不到部署脚本: $BIN_DIR/setup_precommit.sh"
        exit 1
    fi

    # 运行测试
    test_basic_rollback
    test_backup_creation
    test_dryrun_behavior

    # 输出测试结果
    echo -e "${YELLOW}================================================${NC}"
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

    if [[ $FAILED_TESTS -eq 0 ]]; then
        echo -e "\n${GREEN}🎉 所有测试通过！回滚机制工作正常。${NC}"
        return 0
    else
        echo -e "\n${RED}❌ 有 $FAILED_TESTS 个测试失败，需要检查回滚机制。${NC}"
        return 1
    fi
}

# 主函数
main() {
    run_all_tests
}

# 如果直接运行脚本
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi