#!/usr/bin/env bash
#
# UV Performance Benchmark Script
# UV性能基准测试脚本
#
# 测试UV vs pip的安装性能差异，验证10-100倍速度提升的声明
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
MAGENTA='\033[0;35m'
NC='\033[0m' # No Color

# 脚本目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 测试配置
TEST_PACKAGES=(
    "pre-commit"
    "black"
    "flake8"
    "mypy"
    "pytest"
)

# 结果存储
declare -A PIP_TIMES
declare -A UV_TIMES
declare -A SPEEDUP_RATIOS

# 测试结果文件
RESULTS_FILE="${SCRIPT_DIR}/benchmark_results.txt"
RESULTS_JSON="${SCRIPT_DIR}/benchmark_results.json"

# 打印标题
print_header() {
    echo -e "\n${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${CYAN}$1${NC}"
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"
}

# 检查依赖
check_dependencies() {
    print_header "检查依赖"

    # 检查Python
    if ! command -v python3 >/dev/null 2>&1; then
        echo -e "${RED}❌ Python 3未安装${NC}"
        exit 1
    fi
    echo -e "${GREEN}✓ Python 3: $(python3 --version)${NC}"

    # 检查pip
    if ! command -v pip3 >/dev/null 2>&1; then
        echo -e "${RED}❌ pip未安装${NC}"
        exit 1
    fi
    echo -e "${GREEN}✓ pip: $(pip3 --version | cut -d' ' -f2)${NC}"

    # 检查uv
    if ! command -v uv >/dev/null 2>&1; then
        echo -e "${YELLOW}⚠️  UV未安装，将跳过UV性能测试${NC}"
        echo -e "${CYAN}安装UV: curl -LsSf https://astral.sh/uv/install.sh | sh${NC}"
        return 1
    fi
    echo -e "${GREEN}✓ UV: $(uv --version)${NC}"

    return 0
}

# 创建临时虚拟环境
create_temp_venv() {
    local method=$1
    local venv_dir=$2

    if [[ "$method" == "pip" ]]; then
        python3 -m venv "$venv_dir" >/dev/null 2>&1
    elif [[ "$method" == "uv" ]]; then
        uv venv "$venv_dir" >/dev/null 2>&1
    fi
}

# 测试pip安装时间
benchmark_pip() {
    local package=$1
    local test_dir
    test_dir=$(mktemp -d)
    trap "rm -rf '$test_dir'" RETURN

    echo -e "${BLUE}📦 测试 pip install $package...${NC}"

    # 创建虚拟环境
    local venv_dir="$test_dir/venv"
    create_temp_venv "pip" "$venv_dir"

    # 激活虚拟环境
    source "$venv_dir/bin/activate"

    # 清理pip缓存（确保公平比较）
    pip cache purge >/dev/null 2>&1 || true

    # 测量安装时间
    local start_time
    local end_time
    local duration

    start_time=$(date +%s.%N)
    pip install "$package" >/dev/null 2>&1
    end_time=$(date +%s.%N)

    duration=$(echo "$end_time - $start_time" | bc)

    # 停用虚拟环境
    deactivate

    PIP_TIMES["$package"]=$duration
    echo -e "${GREEN}✓ pip安装时间: ${duration}秒${NC}"

    return 0
}

# 测试uv安装时间
benchmark_uv() {
    local package=$1
    local test_dir
    test_dir=$(mktemp -d)
    trap "rm -rf '$test_dir'" RETURN

    echo -e "${BLUE}🚀 测试 uv pip install $package...${NC}"

    # 创建虚拟环境
    local venv_dir="$test_dir/venv"
    create_temp_venv "uv" "$venv_dir"

    # 激活虚拟环境
    source "$venv_dir/bin/activate"

    # 清理uv缓存（确保公平比较）
    uv cache clean >/dev/null 2>&1 || true

    # 测量安装时间
    local start_time
    local end_time
    local duration

    start_time=$(date +%s.%N)
    uv pip install "$package" >/dev/null 2>&1
    end_time=$(date +%s.%N)

    duration=$(echo "$end_time - $start_time" | bc)

    # 停用虚拟环境
    deactivate

    UV_TIMES["$package"]=$duration
    echo -e "${GREEN}✓ UV安装时间: ${duration}秒${NC}"

    return 0
}

# 计算加速比
calculate_speedup() {
    for package in "${TEST_PACKAGES[@]}"; do
        local pip_time="${PIP_TIMES[$package]}"
        local uv_time="${UV_TIMES[$package]}"

        if [[ -n "$pip_time" && -n "$uv_time" ]]; then
            local speedup
            speedup=$(echo "scale=2; $pip_time / $uv_time" | bc)
            SPEEDUP_RATIOS["$package"]=$speedup
        fi
    done
}

# 生成文本报告
generate_text_report() {
    print_header "性能测试结果"

    # 表头
    printf "%-20s %-15s %-15s %-15s\n" "包名" "pip (秒)" "UV (秒)" "加速比"
    printf "%-20s %-15s %-15s %-15s\n" "----" "--------" "-------" "------"

    # 数据行
    local total_pip=0
    local total_uv=0
    local count=0

    for package in "${TEST_PACKAGES[@]}"; do
        local pip_time="${PIP_TIMES[$package]:-N/A}"
        local uv_time="${UV_TIMES[$package]:-N/A}"
        local speedup="${SPEEDUP_RATIOS[$package]:-N/A}"

        printf "%-20s %-15s %-15s %-15s\n" "$package" "$pip_time" "$uv_time" "${speedup}x"

        if [[ "$pip_time" != "N/A" ]]; then
            total_pip=$(echo "$total_pip + $pip_time" | bc)
            count=$((count + 1))
        fi

        if [[ "$uv_time" != "N/A" ]]; then
            total_uv=$(echo "$total_uv + $uv_time" | bc)
        fi
    done

    # 总计行
    printf "%-20s %-15s %-15s %-15s\n" "----" "--------" "-------" "------"

    local avg_speedup="N/A"
    if (( $(echo "$total_uv > 0" | bc -l) )); then
        avg_speedup=$(echo "scale=2; $total_pip / $total_uv" | bc)
    fi

    printf "%-20s %-15s %-15s %-15s\n" "总计" "$total_pip" "$total_uv" "${avg_speedup}x"

    # 结论
    echo ""
    if (( $(echo "$avg_speedup > 10" | bc -l) )); then
        echo -e "${GREEN}🎉 UV性能提升: ${avg_speedup}倍 (超过10倍目标！)${NC}"
    elif (( $(echo "$avg_speedup > 5" | bc -l) )); then
        echo -e "${YELLOW}✓ UV性能提升: ${avg_speedup}倍 (接近10倍目标)${NC}"
    else
        echo -e "${YELLOW}⚠️  UV性能提升: ${avg_speedup}倍 (未达到10倍目标)${NC}"
    fi
}

# 保存文本报告
save_text_report() {
    {
        echo "UV Performance Benchmark Results"
        echo "================================"
        echo ""
        echo "测试日期: $(date '+%Y-%m-%d %H:%M:%S')"
        echo "Python版本: $(python3 --version)"
        echo "pip版本: $(pip3 --version | cut -d' ' -f2)"
        echo "UV版本: $(uv --version 2>/dev/null || echo 'Not installed')"
        echo ""
        echo "测试包列表: ${TEST_PACKAGES[*]}"
        echo ""
        printf "%-20s %-15s %-15s %-15s\n" "包名" "pip (秒)" "UV (秒)" "加速比"
        printf "%-20s %-15s %-15s %-15s\n" "----" "--------" "-------" "------"

        for package in "${TEST_PACKAGES[@]}"; do
            local pip_time="${PIP_TIMES[$package]:-N/A}"
            local uv_time="${UV_TIMES[$package]:-N/A}"
            local speedup="${SPEEDUP_RATIOS[$package]:-N/A}"
            printf "%-20s %-15s %-15s %-15s\n" "$package" "$pip_time" "$uv_time" "${speedup}x"
        done

        echo ""
        echo "报告保存位置: $RESULTS_FILE"
    } > "$RESULTS_FILE"

    echo -e "${GREEN}✓ 文本报告已保存: $RESULTS_FILE${NC}"
}

# 生成JSON报告
generate_json_report() {
    {
        echo "{"
        echo "  \"test_date\": \"$(date -Iseconds)\","
        echo "  \"python_version\": \"$(python3 --version | cut -d' ' -f2)\","
        echo "  \"pip_version\": \"$(pip3 --version | cut -d' ' -f2)\","
        echo "  \"uv_version\": \"$(uv --version 2>/dev/null || echo 'Not installed')\","
        echo "  \"packages\": ["

        local first=true
        for package in "${TEST_PACKAGES[@]}"; do
            if [[ "$first" == false ]]; then
                echo ","
            fi
            first=false

            local pip_time="${PIP_TIMES[$package]:-null}"
            local uv_time="${UV_TIMES[$package]:-null}"
            local speedup="${SPEEDUP_RATIOS[$package]:-null}"

            echo "    {"
            echo "      \"name\": \"$package\","
            echo "      \"pip_time\": $pip_time,"
            echo "      \"uv_time\": $uv_time,"
            echo "      \"speedup\": $speedup"
            echo -n "    }"
        done

        echo ""
        echo "  ]"
        echo "}"
    } > "$RESULTS_JSON"

    echo -e "${GREEN}✓ JSON报告已保存: $RESULTS_JSON${NC}"
}

# 主函数
main() {
    print_header "UV性能基准测试"

    echo -e "${BLUE}测试目标: 验证UV相对于pip的10-100倍速度提升${NC}"
    echo -e "${BLUE}测试包数量: ${#TEST_PACKAGES[@]}${NC}"
    echo -e "${BLUE}测试包: ${TEST_PACKAGES[*]}${NC}\n"

    # 检查依赖
    if ! check_dependencies; then
        echo -e "${RED}❌ 缺少必要依赖，无法运行完整测试${NC}"
        exit 1
    fi

    # 运行pip基准测试
    print_header "Pip性能测试"
    for package in "${TEST_PACKAGES[@]}"; do
        benchmark_pip "$package"
    done

    # 运行uv基准测试
    print_header "UV性能测试"
    for package in "${TEST_PACKAGES[@]}"; do
        benchmark_uv "$package"
    done

    # 计算加速比
    calculate_speedup

    # 生成并显示报告
    generate_text_report

    # 保存报告
    save_text_report
    generate_json_report

    echo -e "\n${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${GREEN}✅ 基准测试完成！${NC}"
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
}

# 运行主函数
main "$@"
