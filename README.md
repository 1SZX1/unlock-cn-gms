# 国行 GMS 解锁（unlock_cn_gms）

简洁、通用的 KernelSU / Magisk / APatch 模块，通过移除国行系统权限 XML 中的 `cn.google.services` 与 `com.google.android.feature.services_updater` 特征声明，恢复快速分享（Quick Share）等 GMS 功能。

- 作者：阐释者（酷安）
- 模块 ID：`unlock_cn_gms`

## 特性

- **自动扫描适配**：安装时扫描常见分区的 `permissions/` 与 `sysconfig/` 目录（含 `/product`、`/odm`、`/my_product`、`/my_bigball` 等），移除未注释的 `cn.google.services` 与 `com.google.android.feature.services_updater` 特征行。
- **保留原始权限与上下文**：自动复刻原文件的权限、属主与 SELinux 上下文。
- **智能让权，避免双重挂载**：
  - 检测到启用中的标准元模块（`module.prop` 含 `metamodule=1|true`）或内置 NoMount（`/data/adb/ksu/mount_mode` 为 `nomount`）时，`post-fs-data.sh` 自动退出，避免在 `/proc/mounts` 留下多余 `bind` 挂载。
  - 无元模块/无内置 NoMount 时，自动回退为 `mount -o bind`（并尝试 `remount,ro,bind`）。
- **手动开关**：
  - 在模块目录创建 `.force-bind`：强制使用 `post-fs-data.sh` 的 `bind` 挂载。
  - 在模块目录创建 `.no-bind`：强制跳过 `post-fs-data.sh` 的 `bind` 挂载。
- **OTA 指纹自动同步**：记录 `ro.build.fingerprint`，日常开机零扫描零写入；仅在系统 OTA 版本指纹变化后的首次开机早期，自动重扫原厂 XML 并原子更新补丁副本（校验非空且含 `<permissions>` 后才替换）。
- **状态检查**：在管理器点击模块「操作」按钮（`action.sh`），可查看特征状态、快速分享入口解析、`mount_mode`、`/proc/mounts` 状态、OTA 同步状态及处理清单。

## 安装与还原

1. 从 [Releases](../../releases) 下载最新的 `unlock-cn-gms-<tag>.zip`。
2. 在 KernelSU / Magisk / APatch 管理器中刷入并重启。
3. 禁用或卸载并重启即可完全还原，不修改任何原系统文件。

> 注：常规 KernelSU / FinaSU 内置 NoMount / 主流元模块均在 `post-fs-data` 之后注入，因此 OTA 后可全自动读取原厂 XML 并同步副本；仅当某个特殊挂载后端在 `post-fs-data.sh` 之前已覆盖原文件时，需重刷一次模块。

## 自动构建

推送形如 `v*` 的标签时，GitHub Actions 会自动：
1. 对所有 `.sh` 脚本执行 `sh -n` 语法检查；
2. 打包生成 `unlock-cn-gms-<tag>.zip`（不含仓库元数据）；
3. 发布到 GitHub Release。
