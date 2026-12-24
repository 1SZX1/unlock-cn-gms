#!/system/bin/sh
# post-fs-data.sh - 无元模块/无内置 NoMount 时回退 bind 挂载，否则让权避免双重挂载

MODDIR="${0%/*}"

# 手动应急开关：.force-bind 强制自己 bind；.no-bind 强制跳过 bind
[ -f "$MODDIR/.no-bind" ] && exit 0

has_mount_provider() {
  # 1. 检测外部启用中的元模块（遵循 KernelSU 标准契约）
  for prop in /data/adb/modules/*/module.prop; do
    [ -f "$prop" ] || continue
    dir="${prop%/module.prop}"
    [ -f "$dir/disable" ] && continue
    [ -f "$dir/remove" ] && continue
    if grep -Eqi '^metamodule=(1|true)' "$prop" 2>/dev/null; then
      return 0
    fi
  done

  # 2. 检测内置 NoMount 配置（不绑定具体发行版名称）
  if [ "$(cat /data/adb/ksu/mount_mode 2>/dev/null)" = "nomount" ]; then
    return 0
  fi

  return 1
}

if [ ! -f "$MODDIR/.force-bind" ] && has_mount_provider; then
  exit 0
fi

# 回退：自行 bind 挂载（兼容 system/<分区> 与模块根 <分区> 两种布局）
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
