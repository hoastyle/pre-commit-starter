#!/bin/bash

# 有问题的shell脚本，用于测试shellcheck

# 问题1: 未引用的变量
name=John
echo Hello $name

# 问题2: 使用ls解析文件名
files=$(ls *.txt)
for f in $files; do
    echo "Processing: $f"
done

# 问题3: 不安全的cd
cd $1

# 问题4: 未检查命令返回值
rm important_file.txt

# 问题5: 使用eval
eval "echo $1"

# 问题6: 数组使用不当
files=("file1.txt" "file2.txt")
echo $files

# 问题7: 字符串比较使用单个等号
if [ $name = "John" ]; then
    echo "Hello John"
fi

# 问题8: 未声明的变量
echo $UNDEFINED_VAR

echo "Script completed"