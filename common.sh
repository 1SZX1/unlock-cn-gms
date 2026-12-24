#!/system/bin/sh
# common.sh - 扫描并同步移除国行 GMS 限制特征的 XML 副本（install 与 OTA 后共用）

# 返回目标 XML 在模块内对应的副本路径（兼容根分区布局与 system/ 布局）
resolve_out_path() {
  moddir="$1"
  rel="$2"
  part="${rel%%/*}"

  case "$rel" in
    system/*)
      echo "$moddir/$rel"
      return
      ;;
  esac

  if [ -f "$moddir/$rel" ]; then
    echo "$moddir/$rel"
  elif [ -f "$moddir/system/$rel" ]; then
    echo "$moddir/system/$rel"
  elif [ -d "$moddir/$part" ] || [ "$KSU" = "true" ] || [ -d /data/adb/ksu ]; then
    echo "$moddir/$rel"
  else
    echo "$moddir/system/$rel"
  fi
}

# 扫描原厂 XML 并同步补丁副本，返回值放入 SYNC_COUNT
sync_cn_gms_xmls() {
  moddir="$1"
  tmp_targets="$moddir/.targets.tmp"
  : > "$tmp_targets"
  SYNC_COUNT=0

  # 收集所有含目标特征的 *.xml（只扫常见 permissions/sysconfig 目录，轻量快速）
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
        grep -qxF "$f" "$tmp_targets" 2>/dev/null || echo "$f" >> "$tmp_targets"
      fi
    done
  done

  # 保留已有清单中仍存在的目标（防止特殊情况下漏扫）
  if [ -f "$moddir/targets.list" ]; then
    while IFS= read -r prev; do
      [ -n "$prev" ] && [ -f "$prev" ] || continue
      grep -qxF "$prev" "$tmp_targets" 2>/dev/null || echo "$prev" >> "$tmp_targets"
    done < "$moddir/targets.list"
  fi

  new_targets="$moddir/.targets.new"
  : > "$new_targets"

  while IFS= read -r target; do
    [ -n "$target" ] || continue
    [ -f "$target" ] || continue

    rel="${target#/}"
    out=$(resolve_out_path "$moddir" "$rel")

    # 若目标已被挂载覆盖，保留旧副本不覆盖（避免读到自身副本）
    if grep -qF " $target " /proc/mounts 2>/dev/null; then
      [ -f "$out" ] && echo "$target" >> "$new_targets"
      continue
    fi

    mkdir -p "${out%/*}"
    tmp_out="${out}.tmp"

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
    ' "$target" > "$tmp_out"

    # 严格校验：非空且含 <permissions> 才替换
    if [ ! -s "$tmp_out" ] || ! grep -q '<permissions' "$tmp_out"; then
      rm -f "$tmp_out"
      [ -f "$out" ] && echo "$target" >> "$new_targets"
      continue
    fi

    # 仅在内容变化时写盘并复刻权限与 SELinux 上下文
    if [ -f "$out" ] && cmp -s "$out" "$tmp_out"; then
      rm -f "$tmp_out"
    else
      mode=$(stat -c '%a' "$target" 2>/dev/null || echo 644)
      ug=$(stat -c '%u:%g' "$target" 2>/dev/null || echo 0:0)
      chmod "$mode" "$tmp_out" 2>/dev/null || chmod 0644 "$tmp_out"
      chown "$ug" "$tmp_out" 2>/dev/null || chown 0:0 "$tmp_out"

      ctx=$(ls -Z "$target" 2>/dev/null | awk '{print $1}')
      case "$ctx" in
        *:*) chcon "$ctx" "$tmp_out" 2>/dev/null || true ;;
      esac

      mv -f "$tmp_out" "$out"
    fi

    echo "$target" >> "$new_targets"
    SYNC_COUNT=$((SYNC_COUNT + 1))
  done < "$tmp_targets"

  rm -f "$tmp_targets"
  if [ -s "$new_targets" ]; then
    mv -f "$new_targets" "$moddir/targets.list"
  else
    rm -f "$new_targets"
  fi
}
