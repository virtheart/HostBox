import 'package:flutter_test/flutter_test.dart';
import 'package:hostbox/core/ssh_provisioner.dart';

void main() {
  test('shellQuote 安全转义单引号', () {
    expect(shellQuote('abc'), "'abc'");
    expect(shellQuote("a'b'c"), r"'a'\''b'\''c'");
  });

  test('stripAnsi 清除终端颜色控制符', () {
    expect(stripAnsi('\x1B[1;32m==> 下载 hostbox\x1B[0m'), '==> 下载 hostbox');
  });

  test('normalizeDomain 去掉协议和末尾斜杠', () {
    expect(normalizeDomain(' HTTPS://Panel.Example.com/ '), 'panel.example.com');
    expect(normalizeDomain('http://box.test///'), 'box.test');
  });

  test('resolveMirror 按模式和地区选择源', () {
    expect(resolveMirror('cn', 'US'), 'cn');
    expect(resolveMirror('global', 'CN'), 'global');
    expect(resolveMirror('auto', 'CN'), 'cn');
    expect(resolveMirror('auto', ''), 'cn');
    expect(resolveMirror('auto', 'GLOBAL'), 'global');
    expect(resolveMirror('auto', 'US'), 'global');
  });

  test('extractLastError 优先提取最后一条 错误： 行', () {
    expect(
      extractLastError([
        '==> 初始化配置',
        '错误：端口 7170 已被占用',
        '普通日志行',
      ]),
      '端口 7170 已被占用',
    );
    expect(extractLastError(['最后一行输出']), '最后一行输出');
    expect(extractLastError([]), '安装脚本执行失败');
  });
}
