#!/bin/bash
# Test script for PyProject Pre-commit Integration Analyzer
# 验证TASK-010的pyproject.toml智能合并分析功能

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
TOOLS_DIR="$PROJECT_ROOT/bin/tools"
BIN_DIR="$PROJECT_ROOT/bin"
TEST_DIR="/tmp/test_pyproject_merge_$$"
TOTAL_TESTS=0
PASSED_TESTS=0

# 清理函数
cleanup() {
    rm -rf "$TEST_DIR" 2>/dev/null || true
}

trap cleanup EXIT

# 初始化测试环境
setup_test_env() {
    mkdir -p "$TEST_DIR"
    cd "$TEST_DIR"
}

# 运行测试
run_test() {
    local test_name=$1
    local test_func=$2

    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    echo -e "${BLUE}测试 $TOTAL_TESTS: $test_name${NC}"

    if $test_func; then
        echo -e "${GREEN}✅ 通过${NC}\n"
        PASSED_TESTS=$((PASSED_TESTS + 1))
    else
        echo -e "${RED}❌ 失败${NC}\n"
    fi
}

# 测试 1: 无 pyproject.toml 的项目
test_no_pyproject() {
    local test_dir="$TEST_DIR/test_no_pyproject"
    mkdir -p "$test_dir"

    # 创建简单的 pre-commit 配置
    cat > "$test_dir/.pre-commit-config.yaml" << 'EOF'
repos:
  - repo: https://github.com/psf/black
    rev: 23.12.1
    hooks:
      - id: black
EOF

    # 运行分析
    local output=$(python3 "$TOOLS_DIR/analyze_pyproject_precommit.py" "$test_dir" 2>&1)

    # 验证输出包含建议
    if echo "$output" | grep -q "项目没有 pyproject.toml"; then
        if echo "$output" | grep -q "建议的 pyproject.toml 模板"; then
            return 0
        fi
    fi

    echo "    输出: $output" | head -5
    return 1
}

# 测试 2: 有 pyproject.toml 但无 [project] 的项目
test_pyproject_no_project_section() {
    local test_dir="$TEST_DIR/test_no_project"
    mkdir -p "$test_dir"

    cat > "$test_dir/.pre-commit-config.yaml" << 'EOF'
repos:
  - repo: https://github.com/psf/black
    rev: 23.12.1
    hooks:
      - id: black
EOF

    cat > "$test_dir/pyproject.toml" << 'EOF'
[tool.mypy]
python_version = "3.8"
EOF

    local output=$(python3 "$TOOLS_DIR/analyze_pyproject_precommit.py" "$test_dir" 2>&1)

    if echo "$output" | grep -q "\[project\] section not found"; then
        return 0
    fi

    return 1
}

# 测试 3: 完整的 pyproject.toml
test_complete_pyproject() {
    local test_dir="$TEST_DIR/test_complete"
    mkdir -p "$test_dir"

    cat > "$test_dir/.pre-commit-config.yaml" << 'EOF'
repos:
  - repo: https://github.com/psf/black
    rev: 23.12.1
    hooks:
      - id: black
EOF

    cat > "$test_dir/pyproject.toml" << 'EOF'
[project]
name = "test-project"
version = "1.0.0"
dependencies = []

[tool.uv]
dev-dependencies = []
EOF

    local output=$(python3 "$TOOLS_DIR/analyze_pyproject_precommit.py" "$test_dir" 2>&1)

    if echo "$output" | grep -q "uv add --dev pre-commit"; then
        return 0
    fi

    return 1
}

# 测试 4: JSON 输出验证
test_json_output() {
    local test_dir="$TEST_DIR/test_json"
    mkdir -p "$test_dir"

    cat > "$test_dir/.pre-commit-config.yaml" << 'EOF'
repos:
  - repo: https://github.com/psf/black
    rev: 23.12.1
    hooks:
      - id: black
EOF

    # 运行并验证 JSON
    local output=$(python3 "$TOOLS_DIR/analyze_pyproject_precommit.py" "$test_dir" --json 2>&1)

    if echo "$output" | python3 -m json.tool > /dev/null 2>&1; then
        # JSON 有效，检查字段
        if echo "$output" | grep -q '"target_dir"'; then
            if echo "$output" | grep -q '"precommit_tools"'; then
                return 0
            fi
        fi
    fi

    echo "    JSON 无效或缺少字段"
    return 1
}

# 测试 5: 工具名称提取
test_tool_name_extraction() {
    local test_dir="$TEST_DIR/test_tools"
    mkdir -p "$test_dir"

    cat > "$test_dir/.pre-commit-config.yaml" << 'EOF'
repos:
  - repo: https://github.com/psf/black
    rev: 23.12.1
    hooks:
      - id: black
  - repo: https://github.com/PyCQA/flake8
    rev: 6.1.0
    hooks:
      - id: flake8
EOF

    local json_output=$(python3 "$TOOLS_DIR/analyze_pyproject_precommit.py" "$test_dir" --json 2>&1)

    # 检查是否正确提取了工具名称
    if echo "$json_output" | grep -q '"tool_name": "black"'; then
        if echo "$json_output" | grep -q '"tool_name": "flake8"'; then
            return 0
        fi
    fi

    return 1
}

# 测试 6: 帮助信息
test_help_output() {
    local output=$(python3 "$TOOLS_DIR/analyze_pyproject_precommit.py" -h 2>&1)

    if echo "$output" | grep -q "usage:" || echo "$output" | grep -q "usage"; then
        return 0
    fi

    return 1
}

# 测试 7: UV 环境检测
test_uv_environment_detection() {
    local test_dir="$TEST_DIR/test_uv"
    mkdir -p "$test_dir"

    cat > "$test_dir/.pre-commit-config.yaml" << 'EOF'
repos:
  - repo: https://github.com/psf/black
    rev: 23.12.1
    hooks:
      - id: black
EOF

    # 创建 uv.lock
    cat > "$test_dir/uv.lock" << 'EOF'
# UV lock file
version = 1
EOF

    local output=$(python3 "$TOOLS_DIR/analyze_pyproject_precommit.py" "$test_dir" 2>&1)

    # 应该识别UV环境
    if echo "$output" | grep -q "项目已使用 UV"; then
        return 0
    fi

    return 1
}

# 测试 8: Pre-commit 工具计数
test_tool_counting() {
    local test_dir="$TEST_DIR/test_counting"
    mkdir -p "$test_dir"

    cat > "$test_dir/.pre-commit-config.yaml" << 'EOF'
repos:
  - repo: https://github.com/psf/black
    rev: 23.12.1
    hooks:
      - id: black
      - id: black-jupyter
  - repo: https://github.com/PyCQA/flake8
    rev: 6.1.0
    hooks:
      - id: flake8
EOF

    local json_output=$(python3 "$TOOLS_DIR/analyze_pyproject_precommit.py" "$test_dir" --json 2>&1)

    # 应该有3个hooks
    if echo "$json_output" | grep -q '"total": 3'; then
        return 0
    fi

    return 1
}

# 主函数
main() {
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}TASK-010 PyProject Pre-commit 集成分析功能测试${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

    setup_test_env

    # 运行所有测试
    run_test "无pyproject.toml项目分析" test_no_pyproject
    run_test "缺少[project]配置" test_pyproject_no_project_section
    run_test "完整pyproject.toml" test_complete_pyproject
    run_test "JSON格式输出" test_json_output
    run_test "工具名称提取" test_tool_name_extraction
    run_test "帮助信息输出" test_help_output
    run_test "UV环境检测" test_uv_environment_detection
    run_test "Pre-commit工具计数" test_tool_counting

    # 总结
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}测试总结${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "总测试数: $TOTAL_TESTS"
    echo -e "通过数: ${GREEN}$PASSED_TESTS${NC}"
    echo -e "失败数: ${RED}$((TOTAL_TESTS - PASSED_TESTS))${NC}"

    if [[ $PASSED_TESTS -eq $TOTAL_TESTS ]]; then
        echo -e "\n${GREEN}✅ 所有测试通过！${NC}\n"
        return 0
    else
        echo -e "\n${RED}❌ 部分测试失败${NC}\n"
        return 1
    fi
}

# 运行主函数
main "$@"
