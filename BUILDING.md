# 构建说明 / Building from source

使用 Python 3.10 以上版本。安装模组只需下载 [Release](https://github.com/SiRanOvO/TinkerlandsPersonalChinese/releases/latest) 中的 ZIP。以下步骤用于从源码重新构建。

This snapshot uses Python 3.10 or newer and the English and Simplified Chinese language files from Steam build 27515571. The build checks their hashes so an updated game cannot silently produce a different compatibility baseline. This check applies to rebuilding the source only.

```sh
python -B build.py "path/to/Tinkerlands" --atlas-from "path/to/downloaded-mod.zip"
```

构建时从本机 Steam 正式版 27515571 读取英文和简体中文两份语言表，从模组附件读取旧版字体补字图集。将附件保存在源码目录外。译文维护在 `translations/`，游戏内的文本关联在 `bindings/`，装备效果校验在 `effects/`。构建结果位于项目根目录。

Keep the downloaded mod archive outside the source directory. Only the generated legacy glyph texture is read from it. The runtime scripts, translation edits, cache bindings, review checks and packaging logic come from this tree. Output is written to the repository root.

To generate the legacy texture independently, supply your own matching legacy Zpix font and install Pillow and NumPy. Run `python -B make_atlas.py path/to/zpix.ttf`, then `python -B build.py path/to/Tinkerlands` without the archive option. PNG encoding can depend on library versions. The current game uses its own Fusion Hans font.
