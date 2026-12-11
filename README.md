![OneTapLock-iOS 项目顶图](assets/onetaplock-readme-banner.png)

# OneTapLock · 一键息屏

OneTapLock 是一款适用于 iOS / iPadOS 的一键锁屏 App，通过 TrollStore 安装。

## 安装

1. 从 [GitHub Releases](https://github.com/AYZ-Ya/OneTapLock-iOS/releases/latest) 下载 `OneTapLock-*.ipa`。
2. 使用 TrollStore 打开 IPA 并安装。
3. 点击主屏幕上的「一键息屏」即可使用。

## 兼容性

- 构建目标：`arm64`
- 版本要求：iOS / iPadOS 14.0 +
- 安装方式：TrollStore 2.x

## 工作原理

应用通过系统私有接口模拟一次电源键短按，并读取系统状态确认息屏和锁定。成功后应用自动退出，失败时提供重试入口。所需权限列在 [entitlements.plist](entitlements.plist) 中。

## 构建

在 Linux 或 WSL 中构建。请先准备 Git、Bash、Python 3，以及包含以下组件的 Theos 环境：

| 组件 | 默认位置 |
| --- | --- |
| iPhone 交叉编译工具链（`clang`、`ldid`） | `$THEOS/toolchain/linux/iphone/bin` |
| iPhoneOS 16.5 SDK | `$THEOS/sdks/iPhoneOS16.5.sdk` |

默认从 `$HOME/theos` 查找以上组件。克隆仓库并运行构建脚本：

```bash
git clone https://github.com/AYZ-Ya/OneTapLock-iOS.git
cd OneTapLock-iOS
bash build.sh
```

脚本会编译 arm64 可执行文件、生成图标，并使用 `ldid` 写入应用权限。生成的安装包位于 `build/OneTapLock-<版本>.ipa`，版本号取自 `Info.plist`。用 TrollStore 打开生成的 IPA 即可安装。

如果 Theos 安装在其他目录，用 `THEOS=/path/to/theos bash build.sh` 指定其位置。也可以单独设置 `IOS_TOOLBIN`（包含 `clang` 和 `ldid` 的目录）、`IOS_SDK`（SDK 目录）和 `BUILD_DIR`（产物输出目录）。

## 许可证

本项目采用 [MIT 许可证](LICENSE)。
