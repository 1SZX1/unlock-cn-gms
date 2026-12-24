#!/system/bin/sh
# action.sh - 在管理器点击「操作」查看简洁状态

MODDIR="${0%/*}"

echo "=== 国行 GMS 解锁 状态 ==="

echo ""
echo "[特征]"
if cmd package has-feature cn.google.services >/dev/null 2>&1; then
  echo "  cn.google.services: TRUE (未生效)"
else
  echo "  cn.google.services: FALSE (已解除)"
fi
if cmd package has-feature com.google.android.feature.services_updater >/dev/null 2>&1; then
  echo "  services_updater: TRUE"
else
  echo "  services_updater: FALSE (已解除)"
fi

echo ""
echo "[快速分享入口]"
cmd package resolve-activity -n com.google.android.gms/.nearby.sharing.main.SettingsMainActivity 2>&1 | grep -E 'name=|No activity' | head -n 2

echo ""
echo "[挂载状态]"
echo "  mount_mode: $(cat /data/adb/ksu/mount_mode 2>/dev/null || echo none)"
[ -f "$MODDIR/.force-bind" ] && echo "  开关: .force-bind"
[ -f "$MODDIR/.no-bind" ] && echo "  开关: .no-bind"
BINDS=$(grep -E 'cn\.google\.services|bds_preference' /proc/mounts 2>/dev/null)
if [ -n "$BINDS" ]; then
  echo "  /proc/mounts (bind 挂载):"
  echo "$BINDS" | awk '{print "    " $2}'
else
  echo "  /proc/mounts: 干净（无 bind 挂载痕迹）"
fi

echo ""
echo "[OTA 同步]"
CUR_FP=$(getprop ro.build.fingerprint)
OLD_FP=$(cat "$MODDIR/.fingerprint" 2>/dev/null)
if [ -n "$CUR_FP" ] && [ "$CUR_FP" = "$OLD_FP" ]; then
  echo "  状态: 已同步当前系统版本"
else
  echo "  状态: 指纹变化，下次重启自动同步"
fi

echo ""
echo "[处理清单]"
cat "$MODDIR/targets.list" 2>/dev/null | sed 's/^/  /' || echo "  (空)"
