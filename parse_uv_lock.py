#!/usr/bin/env python3
"""
UV Lock File Parser - 解析uv.lock文件获取预提交版本

此脚本用于从uv.lock文件中提取pre-commit的锁定版本信息，
确保部署pre-commit时尊重现有项目的版本锁定。

Author: Claude Code
Created: 2025-10-24
"""

import argparse
import json
import sys
from pathlib import Path
from typing import Dict, Optional

try:
    # Python 3.11+自带tomllib
    import tomllib
except ImportError:
    try:
        # Python 3.10及以下需要安装tomli
        import tomli as tomllib
    except ImportError:
        print("错误: 需要安装tomli库来解析TOML文件", file=sys.stderr)
        print("安装命令: pip install tomli", file=sys.stderr)
        sys.exit(1)


class UVLockParser:
    """UV Lock文件解析器"""

    def __init__(self, lock_path: Path):
        """
        初始化解析器

        Args:
            lock_path: uv.lock文件路径
        """
        self.lock_path = lock_path
        self.lock_data = None

    def parse(self) -> bool:
        """
        解析uv.lock文件

        Returns:
            成功返回True，失败返回False
        """
        if not self.lock_path.exists():
            print(f"错误: uv.lock文件不存在: {self.lock_path}", file=sys.stderr)
            return False

        try:
            with open(self.lock_path, 'rb') as f:
                self.lock_data = tomllib.load(f)
            return True
        except Exception as e:
            print(f"错误: 解析uv.lock失败: {e}", file=sys.stderr)
            return False

    def get_precommit_version(self) -> Optional[str]:
        """
        获取pre-commit的锁定版本

        Returns:
            版本字符串，如 "3.5.0"；未找到返回None
        """
        if not self.lock_data:
            return None

        # uv.lock的包列表通常在[[package]]数组中
        packages = self.lock_data.get('package', [])

        for package in packages:
            if package.get('name', '').lower() == 'pre-commit':
                version = package.get('version')
                if version:
                    return version

        return None

    def get_all_locked_versions(self) -> Dict[str, str]:
        """
        获取所有锁定的包及其版本

        Returns:
            {包名: 版本} 字典
        """
        if not self.lock_data:
            return {}

        versions = {}
        packages = self.lock_data.get('package', [])

        for package in packages:
            name = package.get('name')
            version = package.get('version')
            if name and version:
                versions[name.lower()] = version

        return versions

    def generate_report(self) -> Dict:
        """
        生成完整的锁定版本报告

        Returns:
            包含所有信息的字典
        """
        precommit_version = self.get_precommit_version()
        all_versions = self.get_all_locked_versions()

        return {
            "lock_file": str(self.lock_path),
            "lock_exists": self.lock_path.exists(),
            "pre_commit_version": precommit_version,
            "pre_commit_locked": precommit_version is not None,
            "total_packages": len(all_versions),
            "all_packages": all_versions
        }


def main():
    """主函数"""
    parser = argparse.ArgumentParser(
        description="解析uv.lock文件获取pre-commit锁定版本",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
示例:
  %(prog)s /path/to/project              # 检查项目中的uv.lock
  %(prog)s . --json                      # JSON格式输出
  %(prog)s /path/to/project --all        # 显示所有包版本
        """
    )

    parser.add_argument(
        'target_dir',
        nargs='?',
        default='.',
        help='目标项目目录（默认: 当前目录）'
    )

    parser.add_argument(
        '--json',
        action='store_true',
        help='以JSON格式输出结果'
    )

    parser.add_argument(
        '--all',
        action='store_true',
        help='显示所有锁定包的版本'
    )

    args = parser.parse_args()

    # 解析目标目录
    target_dir = Path(args.target_dir).resolve()
    lock_file = target_dir / "uv.lock"

    # 检查uv.lock是否存在
    if not lock_file.exists():
        if args.json:
            result = {
                "lock_file": str(lock_file),
                "lock_exists": False,
                "pre_commit_version": None,
                "pre_commit_locked": False,
                "message": "uv.lock文件不存在"
            }
            print(json.dumps(result, indent=2, ensure_ascii=False))
        else:
            print(f"⚠️  uv.lock文件不存在: {lock_file}")
            print("提示: 项目可能未使用UV进行依赖管理")
        return 1

    # 解析lock文件
    parser_instance = UVLockParser(lock_file)
    if not parser_instance.parse():
        return 1

    # 生成报告
    report = parser_instance.generate_report()

    if args.json:
        # JSON格式输出
        print(json.dumps(report, indent=2, ensure_ascii=False))
    else:
        # 人类可读格式输出
        print("=" * 50)
        print("UV Lock File Analysis")
        print("=" * 50)
        print(f"\n📁 Lock文件: {report['lock_file']}")
        print(f"📦 锁定包总数: {report['total_packages']}")

        if report['pre_commit_locked']:
            print(f"\n✅ Pre-commit版本已锁定: {report['pre_commit_version']}")
        else:
            print("\n⚠️  Pre-commit未在uv.lock中找到")
            print("提示: 可能需要运行 'uv add --dev pre-commit'")

        if args.all and report['all_packages']:
            print("\n📋 所有锁定的包:")
            for name, version in sorted(report['all_packages'].items()):
                marker = "🔒 " if name == "pre-commit" else "   "
                print(f"{marker}{name:30} {version}")

    return 0 if report['pre_commit_locked'] else 1


if __name__ == "__main__":
    sys.exit(main())
