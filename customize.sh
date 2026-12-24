#!/system/bin/sh
# customize.sh - 扫描并生成移除国行 GMS 限制特征的 XML 副本

SKIPUNZIP=0

# 仅保留简洁核心文件，权限统一在末尾设置
TARGETS_FILE="$MODPATH/targets.list"
: > "$TARGETS_FILE"

add_target() {
  [ -f "$1" ] || return 0
  grep -qxF "$1" "$TARGETS_FILE" 2>/dev/null || echo "$1" >> "$TARGETS_FILE"
}

ui_print "=== 国行 GMS 解锁 v1.0.0 ==="

# 扫描常见权限与配置目录（仅 *.xml，兼容各品牌分区布局）
for d in \
  /system/etc/permissions \
  /system_ext/etc/permissions \
  /product/etc/permissions \
  /vendor/etc/permissions \
  /odm/etc/permissions \
  /my_product/etc/permissions \
  /my_bigball/etc/permissions \
  /my_heytap/etc/permissions \
  /my_region/etc/permissions \
  /mi_ext/product/etc/permissions \
  /system/etc/sysconfig \
  /system_ext/etc/sysconfig \
  /product/etc/sysconfig
do
  [ -d "$d" ] || continue
  for f in "$d"/*.xml; do
    [ -f "$f" ] || continue
    if grep -qE 'name="(cn\.google\.services|com\.google\.android\.feature\.services_updater)"' "$f" 2>/dev/null; then
      add_target "$f"
    fi
  done
done

COUNT=0
while IFS= read -r target; do
  [ -n "$target" ] || continue
  rel="${target#/}"
  case "$rel" in
    system/*) out="$MODPATH/$rel" ;;
    *)        out="$MODPATH/system/$rel" ;;
  esac

  mkdir -p "${out%/*}"

  # 删除未注释的 cn.google.services 与 services_updater 特征行
  awk '
    {
      line = $0
      if (line !~ /^[[:space:]]*<!--/ &&
          (index(line, "name=\"cn.google.services\"") > 0 ||
           index(line, "name=\"com.google.android.feature.services_updater\"") > 0)) {
        next
      }
      print line
    }
  ' "$target" > "$out"

  if [ ! -s "$out" ] || ! grep -q '<permissions' "$out"; then
    ui_print "! 跳过异常文件: $target"
    rm -f "$out"
    continue
  fi

  # 复刻原文件权限与 SELinux 上下文
  mode=$(stat -c '%a' "$target" 2>/dev/null || echo 644)
  ug=$(stat -c '%u:%g' "$target" 2>/dev/null || echo 0:0)
  chmod "$mode" "$out" 2>/dev/null || chmod 0644 "$out"
  chown "$ug" "$out" 2>/dev/null || chown 0:0 "$out"

  ctx=$(ls -Z "$target" 2>/dev/null | awk '{print $1}')
  case "$ctx" in
    *:*) chcon "$ctx" "$out" 2>/dev/null || true ;;
  esac

  ui_print "- 已处理: $target"
  COUNT=$((COUNT + 1))
done < "$TARGETS_FILE"

set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
set_perm "$MODPATH/action.sh" 0 0 0755

if [ "$COUNT" -eq 0 ]; then
  ui_print "! 未发现包含 cn.google.services 的 XML"
else
  ui_print "- 共处理 $COUNT 个文件，请重启生效"
fi
ui_print "- 可在管理器点击「操作」查看状态"
