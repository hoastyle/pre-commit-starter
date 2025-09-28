#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""
测试文件：包含多种Python代码问题
用于验证pre-commit的Python检查功能
"""

import os
import sys
import subprocess
import json
import requests
import ast

# 问题1: 行长度超过100字符
very_long_line_that_exceeds_the_maximum_line_length_limit_of_100_characters_and_should_trigger_black_formatting_tool = (
    "这是一个超长行"
)


# 问题2: 缺少类型注解
def calculate_sum(a, b):
    """计算两个数的和"""
    return a + b


# 问题3: 未使用的导入
import math
import datetime
from typing import List, Dict


# 问题4: 潜在的安全问题 - 使用subprocess.shell=True
def execute_command(command):
    """执行系统命令"""
    result = subprocess.run(command, shell=True, capture_output=True, text=True)
    return result.stdout


# 问题5: 字符串格式化问题
name = "World"
message = "Hello, %s" % name  # 应该使用f-string


# 问题6: 缺少文档字符串
class DataProcessor:
    def __init__(self, data):
        self.data = data

    def process(self):
        processed = []
        for item in self.data:
            processed.append(item.upper())
        return processed


# 问题7: 全局变量使用
GLOBAL_CONFIG = {"debug": True, "timeout": 30}


def main():
    # 问题8: 未处理的异常
    try:
        data = requests.get("https://api.example.com/data").json()
        processor = DataProcessor(data)
        result = processor.process()
        print(f"处理结果: {result}")
    except:
        print("发生错误")  # 过于宽泛的异常捕获

    # 问题9: 硬编码的值
    timeout = 30  # 应该从配置中读取

    # 问题10: 代码风格问题
    if GLOBAL_CONFIG["debug"]:
        print("调试模式已启用")

    # 测试类型检查问题
    result = calculate_sum("5", 3)  # 类型不匹配，应该都是数字


if __name__ == "__main__":
    main()
