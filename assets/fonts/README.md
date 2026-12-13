# MiSans

- 来源：小米 MiSans 官方字体（https://hyperos.mi.com/font），从官方 MiSans.zip 的 `ttf/` 目录取用。
- 授权：官方声明面向全球免费商用（含嵌入 App、Web、印刷）。
- 这里只放了 UI 用到的四个字重，避免整包 30 个字重一起进安装包：

| 文件 | 字重 | 用在哪 |
| --- | --- | --- |
| MiSans-Regular.ttf | 400 | 正文、说明文字 |
| MiSans-Medium.ttf | 500 | 次级标签、快捷问题 |
| MiSans-Semibold.ttf | 600 | 底栏标签、按钮 |
| MiSans-Bold.ttf | 700 | 页面大标题 |

四个字重约 30 MB。要压体积可以用 `pyftsubset` 按常用字集裁剪
（举个例：`pyftsubset MiSans-Regular.ttf --text-file=chars.txt --flavor=woff2`），
裁完记得回到 `pubspec.yaml` 改后缀。
