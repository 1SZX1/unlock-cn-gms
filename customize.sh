#!/system/bin/sh
# customize.sh - 安装时扫描生成补丁副本并记录当前系统指纹

SKIPUNZIP=0

. "$MODPATH/common.sh"

ui_print "=== 国行 GMS 解锁 v1.1.0 ==="

sync_cn_gms_xmls "$MODPATH"

CUR_FP=$(getprop ro.build.fingerprint)
if [ "$SYNC_COUNT" -gt 0 ] && [ -n "$CUR_FP" ]; then
  echo "$CUR_FP" > "$MODPATH/.fingerprint"
else
  # 若当前已有挂载/NoMount 生效导致扫不到原厂特征，先继承旧模块副本，待重启早期再自动同步
  OLD_MOD="/data/adb/modules/unlock_cn_gms"
  if [ -f "$OLD_MOD/targets.list" ]; then
    cp -pf "$OLD_MOD/targets.list" "$MODPATH/targets.list"
    while IFS= read -r target; do
      [ -n "$target" ] || continue
      rel="${target#/}"
      for src in "$OLD_MOD/$rel" "$OLD_MOD/system/$rel"; do
        if [ -f "$src" ]; then
          dst=$(resolve_out_path "$MODPATH" "$rel")
          mkdir -p "${dst%/*}"
          cp -af "$src" "$dst"
          break
        fi
      done
    done < "$OLD_MOD/targets.list"
    ui_print "- 当前环境已屏蔽原厂特征，已继承旧副本，下次重启早期自动同步"
  fi
fi

if [ -f "$MODPATH/targets.list" ]; then
  while IFS= read -r target; do
    [ -n "$target" ] && ui_print "- 已处理: $target"
  done < "$MODPATH/targets.list"
fi

set_perm "$MODPATH/common.sh" 0 0 0644
set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
set_perm "$MODPATH/action.sh" 0 0 0755

if [ "$SYNC_COUNT" -gt 0 ]; then
  ui_print "- 共处理 $SYNC_COUNT 个文件，已开启 OTA 指纹自动同步"
elif [ ! -f "$MODPATH/targets.list" ]; then
  ui_print "! 未发现包含 cn.google.services 的 XML"
fi
ui_print "- 请重启生效，可在管理器点击「操作」查看状态"
