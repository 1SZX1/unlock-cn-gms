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
- **状态检查**：在管理器点击模块「操作」按钮（`action.sh`），可查看特征状态、快速分享入口解析、`mount_mode`、`/proc/mounts` 状态及处理清单。

## 安装与还原

1. 从 [Releases](../../releases) 下载最新的 `unlock-cn-gms-<tag>.zip`。
2. 在 KernelSU / Magisk / APatch 管理器中刷入并重启。
3. 禁用或卸载并重启即可完全还原，不修改任何原系统文件。

> 注：由于补丁副本在安装期生成，系统 OTA 更新若修改了相关权限 XML，重新刷入一次模块即可同步。

## 自动构建

推送形如 `v*` 的标签时，GitHub Actions 会自动：
1. 对所有 `.sh` 脚本执行 `sh -n` 语法检查；
2. 打包生成 `unlock-cn-gms-<tag>.zip`（不含仓库元数据）；
3. 发布到 GitHub Release。
