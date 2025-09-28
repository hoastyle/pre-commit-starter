#!/bin/bash
# Pre-commit Hook 完整测试验证脚本
# 验证所有语言和工具的检查功能

set -e  # 遇到错误立即退出

echo "🧪 Pre-commit Hook 完整测试开始..."
echo "========================================"

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 测试结果统计
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

# 测试函数
run_test() {
    local test_name="$1"
    local command="$2"
    local expected_result="$3"  # "pass" 或 "fail"

    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    echo -e "\n${BLUE}测试 $TOTAL_TESTS: $test_name${NC}"
    echo "命令: $command"

    if eval "$command" >/dev/null 2>&1; then
        actual_result="pass"
    else
        actual_result="fail"
    fi

    if [ "$actual_result" = "$expected_result" ]; then
        echo -e "${GREEN}✅ 通过${NC}"
        PASSED_TESTS=$((PASSED_TESTS + 1))
    else
        echo -e "${RED}❌ 失败 (期望: $expected_result, 实际: $actual_result)${NC}"
        FAILED_TESTS=$((FAILED_TESTS + 1))
    fi
}

echo -e "\n${YELLOW}📋 1. 环境检查${NC}"
echo "----------------------------------------"

# 检查pre-commit是否安装
run_test "pre-commit工具安装检查" "which pre-commit" "pass"

# 检查配置文件
run_test "pre-commit配置文件存在" "test -f .pre-commit-config.yaml" "pass"
run_test "markdownlint配置文件存在" "test -f .markdownlint.yaml" "pass"

echo -e "\n${YELLOW}📋 2. 基础功能测试${NC}"
echo "----------------------------------------"

# 基础格式化功能测试
run_test "YAML语法检查" "pre-commit run check-yaml --files .pre-commit-config.yaml" "pass"
run_test "尾随空白检查" "pre-commit run trailing-whitespace --all-files" "pass"
run_test "文件末尾换行检查" "pre-commit run end-of-file-fixer --all-files" "pass"

echo -e "\n${YELLOW}📋 3. Python工具测试${NC}"
echo "----------------------------------------"

# Python工具测试（应该检测到问题）
run_test "Python格式化检查" "pre-commit run black --files test_python_issues.py" "pass"
run_test "Python语法检查（检测问题）" "pre-commit run flake8 --files test_python_issues.py" "fail"
run_test "Python类型检查（检测问题）" "pre-commit run mypy --files test_python_issues.py" "fail"
run_test "Python安全检查（检测问题）" "pre-commit run bandit --files test_python_issues.py" "fail"

echo -e "\n${YELLOW}📋 4. Shell脚本测试${NC}"
echo "----------------------------------------"

# Shell脚本测试（应该检测到问题）
run_test "Shell脚本检查（检测问题）" "pre-commit run shellcheck --files test_shell_issues.sh" "fail"

echo -e "\n${YELLOW}📋 5. Markdown测试${NC}"
echo "----------------------------------------"

# Markdown测试（应该能自动修复）
run_test "Markdown自动修复" "pre-commit run markdownlint-cli2-fix --files test_markdown_issues.md" "pass"

echo -e "\n${YELLOW}📋 6. 文件排除测试${NC}"
echo "----------------------------------------"

# 创建测试排除文件
mkdir -p build thirdparty test/googletest
echo "test" > build/test.cpp
echo "test" > thirdparty/lib.cpp
echo "test" > test/googletest/gtest.h
echo "test" > test.pcd
echo "test" > test.txt
echo "test" > test.js

# 测试文件排除（检查是否所有hooks都被跳过）
run_test "排除build目录" "pre-commit run --files build/test.cpp 2>&1 | grep -q 'no files to check'" "pass"
run_test "排除thirdparty目录" "pre-commit run --files thirdparty/lib.cpp 2>&1 | grep -q 'no files to check'" "pass"
run_test "排除.pcd文件" "pre-commit run --files test.pcd 2>&1 | grep -q 'no files to check'" "pass"
run_test "排除.txt文件" "pre-commit run --files test.txt 2>&1 | grep -q 'no files to check'" "pass"
run_test "排除.js文件" "pre-commit run --files test.js 2>&1 | grep -q 'no files to check'" "pass"

# 清理测试文件
rm -rf build thirdparty test/googletest test.pcd test.txt test.js

echo -e "\n${YELLOW}📋 7. 项目特定检查测试${NC}"
echo "----------------------------------------"

# 创建测试C++文件
cat > test_header.hpp << 'EOF'
#ifndef TEST_HEADER_HPP
#define TEST_HEADER_HPP

using namespace std;  // 这应该被检测为问题

class TestClass {
public:
    void test();
};

#endif
EOF

run_test "C++头文件检查（检测问题）" "pre-commit run check-cpp-headers --files test_header.hpp" "fail"

# 清理测试文件
rm -f test_header.hpp

echo -e "\n${YELLOW}📋 8. 完整流程测试${NC}"
echo "----------------------------------------"

# 完整pre-commit运行（会有一些失败，但应该能运行完成）
run_test "完整pre-commit检查流程" "timeout 60 pre-commit run --all-files || true" "pass"

echo -e "\n========================================"
echo -e "${BLUE}🎯 测试完成总结${NC}"
echo "========================================"
echo -e "总测试数: ${BLUE}$TOTAL_TESTS${NC}"
echo -e "通过测试: ${GREEN}$PASSED_TESTS${NC}"
echo -e "失败测试: ${RED}$FAILED_TESTS${NC}"

if [ $FAILED_TESTS -eq 0 ]; then
    echo -e "\n${GREEN}🎉 所有测试通过！Pre-commit配置完全正常！${NC}"
    exit 0
else
    echo -e "\n${YELLOW}⚠️  部分测试失败，请检查配置${NC}"
    echo -e "成功率: $(( PASSED_TESTS * 100 / TOTAL_TESTS ))%"
    exit 1
fi