#!/bin/bash
# Внимание! Запускать с Live-CD/USB!
# Скрипт уменьшает /home до 6G и отдает все свободное место корню /

set -e

echo "Активация LVM..."
sudo vgchange -ay

echo "Уменьшение /home до 6G..."
sudo e2fsck -f /dev/mapper/debian--vg-home
sudo resize2fs /dev/mapper/debian--vg-home 6G
sudo lvreduce -L 6G /dev/mapper/debian--vg-home

echo "Расширение корневого раздела..."
sudo lvextend -l +100%FREE /dev/mapper/debian--vg-root
sudo e2fsck -f /dev/mapper/debian--vg-root
sudo resize2fs /dev/mapper/debian--vg-root

echo "Готово! Перезагрузитесь в обычную систему."
