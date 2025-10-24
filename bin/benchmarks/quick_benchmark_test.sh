#!/usr/bin/env bash
#
# Quick UV Performance Test
# 快速UV性能测试（轻量级版本，用于验证）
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

echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${CYAN}UV性能快速测试 (轻量级)${NC}"
echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

# 检查依赖
echo -e "${BLUE}检查依赖...${NC}"

if ! command -v python3 >/dev/null 2>&1; then
    echo -e "${RED}❌ Python 3未安装${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Python 3: $(python3 --version)${NC}"

if ! command -v uv >/dev/null 2>&1; then
    echo -e "${YELLOW}⚠️  UV未安装，无法进行性能对比${NC}"
    echo -e "${CYAN}安装UV: curl -LsSf https://astral.sh/uv/install.sh | sh${NC}"
    exit 1
fi
echo -e "${GREEN}✓ UV: $(uv --version)${NC}"

# 测试包（轻量级，安装快）
TEST_PACKAGE="tomli"

echo -e "\n${BLUE}测试包: $TEST_PACKAGE${NC}\n"

# 创建临时目录
TEST_DIR=$(mktemp -d)
trap "rm -rf '$TEST_DIR'" EXIT

# 测试pip
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}测试 pip install $TEST_PACKAGE${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

PIP_VENV="$TEST_DIR/venv_pip"
python3 -m venv "$PIP_VENV" >/dev/null 2>&1
source "$PIP_VENV/bin/activate"

PIP_START=$(date +%s.%N)
pip install "$TEST_PACKAGE" >/dev/null 2>&1
PIP_END=$(date +%s.%N)

deactivate

PIP_TIME=$(echo "$PIP_END - $PIP_START" | bc)
echo -e "${GREEN}✓ pip安装时间: ${PIP_TIME}秒${NC}\n"

# 测试uv
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}测试 uv pip install $TEST_PACKAGE${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

UV_VENV="$TEST_DIR/venv_uv"
uv venv "$UV_VENV" >/dev/null 2>&1
source "$UV_VENV/bin/activate"

UV_START=$(date +%s.%N)
uv pip install "$TEST_PACKAGE" >/dev/null 2>&1
UV_END=$(date +%s.%N)

deactivate

UV_TIME=$(echo "$UV_END - $UV_START" | bc)
echo -e "${GREEN}✓ UV安装时间: ${UV_TIME}秒${NC}\n"

# 计算加速比
SPEEDUP=$(echo "scale=2; $PIP_TIME / $UV_TIME" | bc)

# 显示结果
echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${CYAN}性能对比结果${NC}"
echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

printf "%-20s : %s秒\n" "pip安装时间" "$PIP_TIME"
printf "%-20s : %s秒\n" "UV安装时间" "$UV_TIME"
printf "%-20s : %sx\n" "加速比" "$SPEEDUP"

echo ""

if (( $(echo "$SPEEDUP > 10" | bc -l) )); then
    echo -e "${GREEN}🎉 UV性能提升: ${SPEEDUP}倍 (超过10倍目标！)${NC}"
elif (( $(echo "$SPEEDUP > 5" | bc -l) )); then
    echo -e "${YELLOW}✓ UV性能提升: ${SPEEDUP}倍 (接近10倍目标)${NC}"
else
    echo -e "${YELLOW}⚠️  UV性能提升: ${SPEEDUP}倍${NC}"
    echo -e "${YELLOW}注: 轻量级包的加速比可能较小，完整测试请运行 benchmark_uv_performance.sh${NC}"
fi

echo -e "\n${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}✅ 快速测试完成！${NC}"
echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
