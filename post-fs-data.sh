#!/system/bin/sh
# post-fs-data.sh - OTA 指纹变化时自动同步 XML 副本；无元模块/NoMount 时回退 bind 挂载

MODDIR="${0%/*}"

# 1. 仅在系统指纹变化（OTA 更新）时重新同步原厂 XML，日常开机零扫描零写入
CUR_FP=$(getprop ro.build.fingerprint)
OLD_FP=$(cat "$MODDIR/.fingerprint" 2>/dev/null)
if [ -n "$CUR_FP" ] && [ "$CUR_FP" != "$OLD_FP" ] && [ -f "$MODDIR/common.sh" ]; then
  . "$MODDIR/common.sh"
  sync_cn_gms_xmls "$MODDIR"
  if [ "$SYNC_COUNT" -gt 0 ]; then
    echo "$CUR_FP" > "$MODDIR/.fingerprint"
  fi
fi

# 2. 手动应急开关：.force-bind 强制自己 bind；.no-bind 强制跳过 bind
[ -f "$MODDIR/.no-bind" ] && exit 0

has_mount_provider() {
  # 检测外部启用中的元模块（遵循 KernelSU 标准契约）
  for prop in /data/adb/modules/*/module.prop; do
    [ -f "$prop" ] || continue
    dir="${prop%/module.prop}"
    [ -f "$dir/disable" ] && continue
    [ -f "$dir/remove" ] && continue
    if grep -Eqi '^metamodule=(1|true)' "$prop" 2>/dev/null; then
      return 0
    fi
  done

  # 检测内置 NoMount 配置（不绑定具体发行版名称）
  if [ "$(cat /data/adb/ksu/mount_mode 2>/dev/null)" = "nomount" ]; then
    return 0
  fi

  return 1
}

if [ ! -f "$MODDIR/.force-bind" ] && has_mount_provider; then
  exit 0
fi

# 3. 回退：自行 bind 挂载（兼容模块根 <分区> 与 system/<分区> 两种布局）
TARGETS_FILE="$MODDIR/targets.list"
[ -f "$TARGETS_FILE" ] || exit 0

while IFS= read -r target; do
  [ -n "$target" ] || continue
  [ -f "$target" ] || continue
  grep -qF " $target " /proc/mounts 2>/dev/null && continue

  rel="${target#/}"
  src="$MODDIR/$rel"
  [ -f "$src" ] || src="$MODDIR/system/$rel"
  [ -f "$src" ] || continue

  if mount -o bind "$src" "$target" 2>/dev/null; then
    mount -o remount,ro,bind "$target" 2>/dev/null || true
  fi
done < "$TARGETS_FILE"
