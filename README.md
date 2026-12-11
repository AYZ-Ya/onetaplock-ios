![OneTapLock-iOS 项目顶图](assets/onetaplock-readme-banner.png)

# 一键息屏 · OneTapLock

适用于 TrollStore 的 iPhone 和 iPad 锁屏工具。轻点主屏幕图标即可息屏并锁定设备。锁屏后应用自动退出，失败时可手动重试。

## 安装

1. 从 [GitHub Releases](https://github.com/AYZ-Ya/OneTapLock-iOS/releases/latest) 下载 `OneTapLock-*.ipa`。
2. 用 TrollStore 打开 IPA 并安装。
3. 点击主屏幕上的「一键息屏」。可在 TrollStore 的应用列表中卸载。

## 兼容性

构建目标为 arm64，最低部署版本为 iOS 14.0。

| 设备 | 系统 | 已验证版本与环境 |
| --- | --- | --- |
| iPad mini 5 | iPadOS 14.3 | 0.1.3 在 Taurine 越狱状态下通过，0.1.1 在重启后未激活越狱的状态下通过 |
| iPhone SE（第一代） | iOS 15.8.3 | 0.1.4 在越狱状态下通过。已验证点击图标后息屏并锁定，解锁后未再次触发锁屏 |

0.1.4 的未越狱运行情况及其他系统版本尚待验证。

## 实现

应用通过 iOS 私有接口发送一次电源键短按，随后读取系统锁屏状态。私有权限列在 [entitlements.plist](entitlements.plist) 中，由 TrollStore 在安装时保留。应用无网络请求、常驻服务和文件日志。TrollStore 的权限机制见 [项目说明](https://github.com/opa334/TrollStore#features)。

## 构建

需要 Linux 或 WSL、Theos 的 Linux iPhone 工具链（含 clang 和 ldid）、iPhoneOS 16.5 SDK，以及 Python 3。克隆源码后在仓库根目录执行：

```bash
THEOS="$HOME/theos" bash build.sh
```

默认生成 `build/OneTapLock-0.1.4.ipa`。可设置 `IOS_TOOLBIN`、`IOS_SDK` 和 `BUILD_DIR`，分别指定工具链、SDK 和输出目录。图标由构建脚本生成。

## 许可证

本项目采用 [MIT 许可证](LICENSE)。
