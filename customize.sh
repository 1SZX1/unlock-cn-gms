#!/system/bin/sh
# customize.sh - 安装时扫描生成补丁副本并记录当前系统指纹

SKIPUNZIP=0

. "$MODPATH/common.sh"

ui_print "=== 国行 GMS 解锁 v1.1.0 ==="

sync_cn_gms_xmls "$MODPATH"

CUR_FP=$(getprop ro.build.fingerprint)
if [ "$SYNC_COUNT" -gt 0 ] && [ -n "$CUR_FP" ]; then
  echo "$CUR_FP" > "$MODPATH/.fingerprint"
fi

if [ -f "$MODPATH/targets.list" ]; then
  while IFS= read -r target; do
    [ -n "$target" ] && ui_print "- 已处理: $target"
  done < "$MODPATH/targets.list"
fi

set_perm "$MODPATH/common.sh" 0 0 0644
set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
set_perm "$MODPATH/action.sh" 0 0 0755

if [ "$SYNC_COUNT" -eq 0 ]; then
  ui_print "! 未发现包含 cn.google.services 的 XML"
else
  ui_print "- 共处理 $SYNC_COUNT 个文件，已开启 OTA 指纹自动同步"
fi
ui_print "- 请重启生效，可在管理器点击「操作」查看状态"
