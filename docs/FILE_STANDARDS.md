# 文件标准和质量要求

## 概述

本文档详细说明在当前pre-commit配置下，不同文件类型的质量要求、检查内容和达到的效果。所有要求都基于企业级代码质量标准制定。

## 🎯 总体效果

### 自动修复能力

* **90%+问题自动修复**: 大部分格式和风格问题无需人工干预
* **即时反馈**: 提交时自动检查和修复，提升开发效率
* **一致性保证**: 团队代码风格完全统一
* **质量提升**: 自动检测安全漏洞和最佳实践违规

### 检查层级

1. **第一层**: 基础格式修复（最快）
2. **第二层**: 代码格式化（自动修复）
3. **第三层**: Python质量检查
4. **第四层**: Shell脚本检查
5. **第五层**: 专用文件格式化
6. **第六层**: 项目特定检查

---

## 📋 通用文件要求

### 适用于所有文件类型

#### ✅ 自动修复内容

| 项目 | 要求 | 检查工具 | 修复效果 |
|------|------|----------|----------|
| **尾随空白** | 禁止行尾空白字符 | trailing-whitespace | 自动移除所有行尾空白 |
| **文件末尾** | 必须以单个换行符结束 | end-of-file-fixer | 自动添加或修正换行符 |
| **行尾格式** | 统一使用Unix LF | mixed-line-ending | 自动转换CRLF为LF |
| **大文件检查** | 最大1MB限制 | check-added-large-files | 阻止大文件提交 |
| **合并冲突** | 禁止冲突标记 | check-merge-conflict | 检测未解决冲突 |

#### 📝 质量标准

* **编码格式**: 统一使用UTF-8
* **文件权限**: 可执行文件必须有正确的shebang
* **命名规范**: 遵循项目约定的文件命名规则

---

## 🐍 Python文件 (.py)

### 代码格式化 - Black

#### ✅ Black自动修复内容

| 格式项目 | 要求 | 示例 |
|----------|------|------|
| **行长度** | 最大100字符 | 自动换行和重新格式化 |
| **引号统一** | 优先使用双引号 | `'hello'` → `"hello"` |
| **空格规范** | 操作符周围空格 | `a+b` → `a + b` |
| **缩进标准** | 4空格缩进 | 自动调整缩进层级 |
| **括号对齐** | 多行括号对齐 | 函数参数自动对齐 |

```python
# 修复前
def badly_formatted_function(x,y,z):
    return x+y+z

# 修复后 (Black自动格式化)
def badly_formatted_function(x, y, z):
    return x + y + z
```

### 语法检查 - Flake8

#### 🔍 Flake8检查内容

| 检查类型 | 错误代码 | 说明 | 处理方式 |
|----------|----------|------|----------|
| **未使用导入** | F401 | 导入但未使用的模块 | 手动删除 |
| **行长度** | E501 | 超过100字符 | Black自动修复 |
| **空行规范** | E302/E303 | 函数间空行要求 | 手动调整 |
| **导入顺序** | I100-I202 | 导入语句排序 | 手动重排 |
| **变量未使用** | F841 | 定义但未使用变量 | 手动删除 |

```python
# 问题示例
import os
import sys
import unused_module  # F401: 未使用导入

def function_with_long_line():
    very_long_variable_name = "这行超过100字符限制会被flake8检测到"  # E501
```

### 类型检查 - MyPy

#### 🔍 MyPy类型检查

| 检查类型 | 要求 | 示例 |
|----------|------|------|
| **函数注解** | 必须有类型注解 | `def func(a: int, b: str) -> bool:` |
| **变量注解** | 复杂类型需注解 | `items: List[Dict[str, Any]] = []` |
| **返回类型** | 明确返回类型 | `-> Optional[int]` |
| **类型一致性** | 类型使用一致 | 检测类型错误 |

```python
# 要求的标准写法
from typing import List, Optional

def process_items(items: List[str]) -> Optional[int]:
    """处理字符串列表，返回处理数量"""
    if not items:
        return None
    return len(items)
```

### 安全检查 - Bandit

#### 🔍 安全漏洞检测

| 漏洞类型 | 检查代码 | 危险示例 | 安全写法 |
|----------|----------|----------|----------|
| **命令注入** | B602 | `subprocess.run(user_input, shell=True)` | 使用参数列表 |
| **SQL注入** | B608 | 字符串拼接SQL | 使用参数化查询 |
| **eval使用** | B307 | `eval(user_input)` | 使用ast.literal_eval |
| **硬编码密码** | B105 | 代码中明文密码 | 使用环境变量 |

```python
# ❌ 危险写法
import subprocess
result = subprocess.run(user_input, shell=True)  # B602

# ✅ 安全写法
import subprocess
result = subprocess.run([command, arg1, arg2], capture_output=True)
```

---

## ⚡ C/C++文件 (.cpp, .hpp, .c, .h)

### 代码格式化 - clang-format

#### ✅ clang-format自动修复

| 格式项目 | 要求 | 效果 |
|----------|------|------|
| **缩进风格** | 使用项目.clang-format | 统一缩进格式 |
| **括号位置** | 遵循配置的风格 | 自动调整括号位置 |
| **空格规范** | 操作符和关键字空格 | 统一空格使用 |
| **行长度** | 按配置限制 | 自动换行 |

```cpp
// 修复前
#include<iostream>
#include<vector>
int main(){
std::vector<int>numbers={1,2,3};
for(auto n:numbers){std::cout<<n<<" ";}
return 0;
}

// 修复后 (clang-format自动格式化)
#include <iostream>
#include <vector>

int main() {
    std::vector<int> numbers = {1, 2, 3};
    for (auto n : numbers) {
        std::cout << n << " ";
    }
    return 0;
}
```

### 头文件检查 - 项目特定规则

#### 🔍 C++头文件检查

| 检查项目 | 要求 | 违规示例 | 正确写法 |
|----------|------|----------|----------|
| **头文件保护** | 必须有保护机制 | 缺少#pragma once | `#pragma once` |
| **命名空间使用** | 头文件禁用using | `using namespace std;` | 使用完整命名空间 |
| **包含顺序** | 标准库在前 | 混乱的include顺序 | 按规范排序 |

```cpp
// ✅ 标准头文件写法
#pragma once

#include <iostream>
#include <vector>
#include <string>

#include "project_header.h"

namespace project {
    class MyClass {
        // 不要在头文件中使用 using namespace std;
        std::string getName() const;
    };
}
```

---

## 🐚 Shell脚本 (.sh)

### 脚本检查 - ShellCheck

#### 🔍 ShellCheck检查内容

| 检查类型 | 错误代码 | 问题描述 | 修复方法 |
|----------|----------|----------|----------|
| **变量引用** | SC2086 | 未引用的变量 | 使用双引号 |
| **命令替换** | SC2006 | 使用反引号 | 改用$() |
| **数组遍历** | SC2045 | 不安全的文件遍历 | 使用数组或find |
| **cd检查** | SC2164 | cd可能失败 | 添加错误检查 |
| **变量声明** | SC2155 | 声明赋值分离 | 分开声明和赋值 |

```bash
# ❌ 问题写法
name=John
echo Hello $name  # SC2086: 需要引用

files=$(ls *.txt)  # SC2045: 不安全
for f in $files; do
    echo $f  # SC2086: 需要引用
done

cd $1  # SC2164: 可能失败
rm important_file.txt

# ✅ 正确写法
name="John"
echo "Hello $name"

# 使用数组处理文件
files=(*.txt)
for f in "${files[@]}"; do
    echo "$f"
done

# 检查cd结果
if cd "$1"; then
    rm important_file.txt
else
    echo "Failed to change directory" >&2
    exit 1
fi
```

#### 📝 最佳实践要求

* 脚本开头必须有shebang: `#!/bin/bash`
* 使用`set -e`进行错误处理
* 所有变量使用双引号引用
* 使用`$(...)`代替反引号
* 检查命令执行结果

---

## 📝 Markdown文件 (.md)

### 格式检查 - markdownlint-cli2-fix

#### ✅ Markdown自动修复

| 格式项目 | 规则代码 | 要求 | 自动修复效果 |
|----------|----------|------|--------------|
| **标题格式** | MD018 | 标题后需要空格 | `#标题` → `# 标题` |
| **列表格式** | MD032 | 列表前后空行 | 自动添加空行 |
| **代码块** | MD040 | 必须指定语言 | 提醒添加语言标记 |
| **链接格式** | MD034 | 裸URL转链接 | 自动格式化链接 |

```markdown
<!-- 修复前 -->
#标题没有空格
这是内容

##另一个标题
- 列表项1
* 列表项2（不一致）
    - 错误的缩进

代码块前后没有空行
```python
print("test")
```

没有空行

<!-- 修复后 -->
# 标题没有空格

这是内容

## 另一个标题

* 列表项1
* 列表项2
  * 正确的缩进

代码块前后没有空行

```python
print("test")
```

没有空行

```markdown

#### 🔍 质量要求
| 检查项目 | 要求 | 说明 |
|----------|------|------|
| **标题层级** | 逐级递增 | 不能跳级（如H1直接到H3） |
| **链接有效性** | 内部链接可达 | 检查相对路径有效性 |
| **代码块语言** | 必须指定 | 提升代码高亮效果 |
| **表格格式** | 对齐规范 | 表格列对齐 |

---

## 📄 配置文件

### YAML文件 (.yaml, .yml)

#### ✅ Prettier自动修复

| 格式项目 | 要求 | 自动修复效果 |
|----------|------|--------------|
| **缩进规范** | 统一2空格缩进 | 自动调整缩进层级 |
| **键值格式** | 冒号后空格 | `key:value` → `key: value` |
| **列表格式** | 统一列表缩进 | 自动对齐列表项 |
| **数组格式** | 标准数组空格 | `["a","b"]` → `["a", "b"]` |
| **注释位置** | 优化注释空格 | 调整注释位置和间距 |

```yaml
# 修复前
database:
  host:localhost
  port:5432
  name   :   myapp
tags:["production","web","nodejs"]

# 修复后 (Prettier自动格式化)
database:
  host: localhost
  port: 5432
  name: myapp
tags: ["production", "web", "nodejs"]
```

### 🔍 YAML语法检查

* **语法正确性**: 确保YAML语法无误
* **结构验证**: 检查嵌套和层级关系
* **类型一致性**: 验证数据类型正确性

### JSON文件 (.json)

#### 🔍 JSON语法检查

* **语法正确性**: 确保JSON格式有效
* **格式规范**: 标准JSON缩进
* **编码要求**: UTF-8编码

```json
{
  "name": "project",
  "version": "1.0.0",
  "dependencies": {
    "express": "^4.18.0"
  }
}
```

### CMake文件 (CMakeLists.txt, .cmake)

#### ✅ 自动格式化

| 格式项目 | 要求 | 效果 |
|----------|------|------|
| **缩进规范** | 统一缩进风格 | 自动调整缩进 |
| **命令格式** | 标准命令格式 | 统一大小写和格式 |
| **注释对齐** | 注释格式统一 | 对齐和美化注释 |

---

## 🚫 排除规则

### 自动排除的目录

```regex
^(build/|thirdparty/|test/googletest/|test/GtestSample/|test/GtestExample/|jquery-easyui-1.7.0/|cmake-build-debug/|cmake-build-release/|third_party/|external/|vendor/|\.cache/)
```

### 自动排除的文件类型

```regex
.*\.(pcd|txt|js)$
```

### 排除原因

| 目录/文件类型 | 排除原因 | 影响 |
|---------------|----------|------|
| build/ | 构建产物 | 避免检查编译输出 |
| thirdparty/ | 第三方代码 | 不应修改外部库 |
| *.pcd | 二进制点云数据 | 非文本文件 |
| *.txt | 数据文件 | 通常为配置或数据 |
| *.js | JavaScript文件 | 超出当前项目范围 |

---

## 📊 性能指标

### 检查性能

* **增量检查**: <5秒（仅检查变更文件）
* **全量检查**: <30秒（检查所有文件）
* **自动修复**: <10秒（大部分问题）

### 修复率统计

* **格式问题**: 95%自动修复
* **风格问题**: 90%自动修复
* **语法错误**: 100%检测，需手动修复
* **安全问题**: 100%检测，需手动修复

---

## 🔧 配置自定义

### 项目特定调整

1. **修改.pre-commit-config.yaml**: 调整工具参数
2. **更新.markdownlint.yaml**: 自定义Markdown规则
3. **配置.clang-format**: C++代码风格
4. **设置项目排除**: 添加特定排除规则

### 工具版本更新

```bash
# 更新所有工具到最新版本
pre-commit autoupdate

# 更新后重新安装
pre-commit install --install-hooks
```

---

## 📞 技术支持

### 常见问题

1. **pre-commit失败**: 检查Python环境和工具安装
2. **格式修复失败**: 确保文件权限正确
3. **自定义规则**: 参考各工具官方文档

### 调试方法

```bash
# 手动运行特定检查
pre-commit run <hook-name> --all-files

# 查看详细错误
pre-commit run --verbose

# 跳过特定检查（临时）
SKIP=<hook-name> git commit -m "message"
```

这个配置确保了企业级的代码质量标准，通过自动化检查和修复大幅提升开发效率和代码一致性。
