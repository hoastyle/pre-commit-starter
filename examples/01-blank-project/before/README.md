# Before: 空白项目初始状态

这个目录展示项目集成pre-commit之前的状态。

## 项目结构

```
my-new-project/
├── .git/                 # Git仓库（已初始化）
├── .gitignore            # 基本的Python忽略规则
├── src/
│   └── __init__.py      # 空的包初始化文件
├── tests/
│   └── __init__.py      # 空的测试包
├── docs/                # 文档目录（空）
└── README.md            # 项目说明
```

## 特点

- ✅ 已初始化Git仓库
- ✅ 基本的Python项目结构
- ❌ 没有代码质量检查工具
- ❌ 没有自动格式化
- ❌ 没有Git hooks

## 下一步

运行以下命令集成pre-commit：

```bash
# 从pre-commit-starter目录
./setup_precommit_smart.sh /path/to/my-new-project
```

查看[README.md](../README.md)了解完整步骤。
