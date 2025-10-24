#!/usr/bin/env bash
#
# Test script for UV lock file parsing functionality
# 测试uv.lock文件解析功能
#
# Author: Claude Code
# Created: 2025-10-24

set -euo pipefail

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# 脚本目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
TOOLS_DIR="$PROJECT_ROOT/bin/tools"
BIN_DIR="$PROJECT_ROOT/bin"
PARSER_SCRIPT="$TOOLS_DIR/parse_uv_lock.py"

# 测试计数器
TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0

# 测试函数
run_test() {
    local test_name=$1
    local test_func=$2

    echo -e "\n${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${CYAN}测试 $((TESTS_RUN + 1)): $test_name${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    TESTS_RUN=$((TESTS_RUN + 1))

    if $test_func; then
        echo -e "${GREEN}✅ 测试通过: $test_name${NC}"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "${RED}❌ 测试失败: $test_name${NC}"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

# 测试1: 检查parse_uv_lock.py脚本存在且可执行
test_script_exists() {
    if [[ ! -f "$PARSER_SCRIPT" ]]; then
        echo -e "${RED}错误: parse_uv_lock.py不存在${NC}"
        return 1
    fi

    if [[ ! -x "$PARSER_SCRIPT" ]]; then
        echo -e "${YELLOW}警告: parse_uv_lock.py不可执行，正在添加执行权限${NC}"
        chmod +x "$PARSER_SCRIPT"
    fi

    echo -e "${GREEN}✓ parse_uv_lock.py存在且可执行${NC}"
    return 0
}

# 测试2: 解析包含pre-commit的uv.lock
test_parse_with_precommit() {
    local test_dir
    test_dir=$(mktemp -d)
    trap "rm -rf '$test_dir'" RETURN

    # 创建模拟的uv.lock文件
    cat > "$test_dir/uv.lock" << 'EOF'
version = 1
requires-python = ">=3.8"

[[package]]
name = "pre-commit"
version = "3.5.0"
source = { registry = "https://pypi.org/simple" }
dependencies = [
    { name = "cfgv" },
    { name = "identify" },
    { name = "nodeenv" },
    { name = "pyyaml" },
    { name = "virtualenv" },
]

[[package]]
name = "cfgv"
version = "3.4.0"
source = { registry = "https://pypi.org/simple" }

[[package]]
name = "identify"
version = "2.5.33"
source = { registry = "https://pypi.org/simple" }
EOF

    echo -e "${BLUE}测试解析包含pre-commit的uv.lock...${NC}"

    # 运行解析器
    local result
    result=$("$PARSER_SCRIPT" "$test_dir" --json)

    # 检查JSON输出
    local version
    version=$(echo "$result" | python3 -c "import sys, json; print(json.load(sys.stdin).get('pre_commit_version', ''))")

    if [[ "$version" == "3.5.0" ]]; then
        echo -e "${GREEN}✓ 成功提取版本: $version${NC}"
        return 0
    else
        echo -e "${RED}✗ 版本提取失败，期望: 3.5.0, 实际: $version${NC}"
        return 1
    fi
}

# 测试3: 解析不包含pre-commit的uv.lock
test_parse_without_precommit() {
    local test_dir
    test_dir=$(mktemp -d)
    trap "rm -rf '$test_dir'" RETURN

    # 创建不包含pre-commit的uv.lock文件
    cat > "$test_dir/uv.lock" << 'EOF'
version = 1
requires-python = ">=3.8"

[[package]]
name = "requests"
version = "2.31.0"
source = { registry = "https://pypi.org/simple" }

[[package]]
name = "flask"
version = "2.3.0"
source = { registry = "https://pypi.org/simple" }
EOF

    echo -e "${BLUE}测试解析不包含pre-commit的uv.lock...${NC}"

    # 运行解析器
    local result
    result=$("$PARSER_SCRIPT" "$test_dir" --json)

    # 检查是否正确识别pre-commit未锁定
    local pre_commit_locked
    pre_commit_locked=$(echo "$result" | python3 -c "import sys, json; print(json.load(sys.stdin).get('pre_commit_locked', False))")

    if [[ "$pre_commit_locked" == "False" ]]; then
        echo -e "${GREEN}✓ 正确识别pre-commit未锁定${NC}"
        return 0
    else
        echo -e "${RED}✗ 应该识别为未锁定${NC}"
        return 1
    fi
}

# 测试4: 处理不存在的uv.lock文件
test_no_lock_file() {
    local test_dir
    test_dir=$(mktemp -d)
    trap "rm -rf '$test_dir'" RETURN

    echo -e "${BLUE}测试处理不存在的uv.lock文件...${NC}"

    # 运行解析器（应该返回错误状态）
    if "$PARSER_SCRIPT" "$test_dir" --json > /dev/null 2>&1; then
        echo -e "${RED}✗ 应该返回非零退出码${NC}"
        return 1
    else
        echo -e "${GREEN}✓ 正确处理不存在的uv.lock文件${NC}"
        return 0
    fi
}

# 测试5: 文本格式输出
test_text_output() {
    local test_dir
    test_dir=$(mktemp -d)
    trap "rm -rf '$test_dir'" RETURN

    # 创建模拟的uv.lock文件
    cat > "$test_dir/uv.lock" << 'EOF'
version = 1
requires-python = ">=3.8"

[[package]]
name = "pre-commit"
version = "3.6.0"
source = { registry = "https://pypi.org/simple" }
EOF

    echo -e "${BLUE}测试文本格式输出...${NC}"

    # 运行解析器（文本格式）
    local output
    output=$("$PARSER_SCRIPT" "$test_dir" 2>&1)

    if echo "$output" | grep -q "3.6.0"; then
        echo -e "${GREEN}✓ 文本格式输出正常${NC}"
        return 0
    else
        echo -e "${RED}✗ 文本格式输出异常${NC}"
        echo "$output"
        return 1
    fi
}

# 测试6: --all参数显示所有包
test_all_packages() {
    local test_dir
    test_dir=$(mktemp -d)
    trap "rm -rf '$test_dir'" RETURN

    # 创建包含多个包的uv.lock文件
    cat > "$test_dir/uv.lock" << 'EOF'
version = 1
requires-python = ">=3.8"

[[package]]
name = "pre-commit"
version = "3.5.0"
source = { registry = "https://pypi.org/simple" }

[[package]]
name = "black"
version = "23.12.1"
source = { registry = "https://pypi.org/simple" }

[[package]]
name = "flake8"
version = "6.1.0"
source = { registry = "https://pypi.org/simple" }
EOF

    echo -e "${BLUE}测试--all参数显示所有包...${NC}"

    # 运行解析器（--all）
    local output
    output=$("$PARSER_SCRIPT" "$test_dir" --all 2>&1)

    if echo "$output" | grep -q "black" && echo "$output" | grep -q "flake8"; then
        echo -e "${GREEN}✓ --all参数工作正常，显示所有包${NC}"
        return 0
    else
        echo -e "${RED}✗ --all参数不工作${NC}"
        return 1
    fi
}

# 测试7: Bash脚本语法检查
test_bash_syntax() {
    echo -e "${BLUE}测试setup_precommit_smart.sh语法...${NC}"

    local setup_script="$BIN_DIR/setup_precommit_smart.sh"

    if bash -n "$setup_script" 2>&1; then
        echo -e "${GREEN}✓ Bash语法检查通过${NC}"
        return 0
    else
        echo -e "${RED}✗ Bash语法检查失败${NC}"
        return 1
    fi
}

# 测试8: check_uv_lock_version函数存在性
test_function_exists() {
    echo -e "${BLUE}测试check_uv_lock_version函数存在...${NC}"

    local setup_script="$BIN_DIR/setup_precommit_smart.sh"

    if grep -q "check_uv_lock_version()" "$setup_script"; then
        echo -e "${GREEN}✓ check_uv_lock_version函数已添加${NC}"
        return 0
    else
        echo -e "${RED}✗ check_uv_lock_version函数未找到${NC}"
        return 1
    fi
}

# 主函数
main() {
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${CYAN}UV Lock File Parsing Test Suite${NC}"
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    # 运行所有测试
    run_test "检查parse_uv_lock.py脚本" test_script_exists
    run_test "解析包含pre-commit的uv.lock" test_parse_with_precommit
    run_test "解析不包含pre-commit的uv.lock" test_parse_without_precommit
    run_test "处理不存在的uv.lock文件" test_no_lock_file
    run_test "文本格式输出" test_text_output
    run_test "显示所有包（--all参数）" test_all_packages
    run_test "Bash脚本语法检查" test_bash_syntax
    run_test "check_uv_lock_version函数存在性" test_function_exists

    # 输出测试总结
    echo -e "\n${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${CYAN}测试总结${NC}"
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "总测试数: $TESTS_RUN"
    echo -e "${GREEN}通过: $TESTS_PASSED${NC}"
    echo -e "${RED}失败: $TESTS_FAILED${NC}"

    if [[ $TESTS_FAILED -eq 0 ]]; then
        echo -e "\n${GREEN}✅ 所有测试通过！${NC}"
        return 0
    else
        echo -e "\n${RED}❌ 有 $TESTS_FAILED 个测试失败${NC}"
        return 1
    fi
}

# 运行主函数
main "$@"
