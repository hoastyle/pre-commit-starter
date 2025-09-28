# 第一优先级需求

构建pre-commit hook，有以下要求（支持检测并自修复）:

* 只检查增量相关文件
* 支持c c++验证，格式验证即可, 无需静态工具（静态工具放在push阶段考虑）
  * 使用已有的.clang-format文件
  * 静态代码分析: 添加 cppcheck 或 clang-tidy
  * 内存安全检查: 检测潜在的内存泄漏和缓冲区溢出
  * 现代 C++ 标准: 确保代码符合 C++17/20 标准
  * 性能分析: 识别性能瓶颈和优化机会
* 支持python验证
  * 代码风格: 使用 black 进行自动格式化
  * 语法检查: 使用 flake8 进行语法和风格检查
  * 类型检查: 添加 mypy 进行静态类型检查
  * 安全扫描: 使用 bandit 检测安全问题
  * 暂时不考虑 依赖检查: 验证依赖包的安全性和版本兼容性
* 支持shell脚本验证
  * 语法检查: 使用 shellcheck 检测语法错误和不良实
  * 最佳实践: 遵循 Shell 脚本编写标准
  * 暂时不考虑: 安全扫描: 检测命令注入、路径遍历等安全问题
  * 暂时不考虑: 可移植性: 确保脚本在不同 Unix 系统上兼容
* 支持cmake文件验证, cmake-format
* 支持md文件验证, markdownlint
* 支持yaml文件验证, check-yaml
* 支持json syntax验证, check-json
* remove trailing whitespace, trailing-whitespace
* Normalize line endings to Unix LF, mixed-line-ending
* Large File Size验证, check-added-large-files

目录排除: 完善所有第三方库排除规则
文件类型排除: 系统化配置 .pcd, .txt, .js 文件排除
智能排除: 支持正则表达式和通配符组合
例外处理: 关键配置文件的例外规则

exclude以下目录或者文件类型
目录

* build
* thirdparty
* test/googletest
* test/GtestSample
* test/GtestExample
* jquery-easyui-1.7.0

如果还有其他第三方的库，也需要exclude。

文件类型

* pcd
* txt
* js

# 第二优先级需求

自动化修复增强

* 智能修复: 更多错误的自动修复能力
* 修复报告: 生成详细的修复日志和影响分析
* 回滚机制: 错误修复的安全回滚功能
* 修复验证: 修复后的自动验证机制
