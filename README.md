# 🖥️ Homelab Infrastructure Core

[← Back to Area57 Homelab](https://github.com/Paul-Kurenkov/area57-homelab)

Базовые настройки инфраструктуры для лаборатории **Area57**: развертывание DNS-серверов, работа с логическими томами (LVM), настройка сети и удаленного доступа (RDP/VNC).

## 🏗️ Компоненты

В этом репозитории собраны инструкции и конфиги для настройки «фундамента» лаборатории.

| Компонент | Назначение |
| :--- | :--- |
| **Bind9** | Основной DNS-сервер с зонами (например, `area57.test`) |
| **Unbound** | Кэширующий DNS-резолвер (для быстрого доступа к внешним ресурсам) |
| **LVM** | Переразметка дискового пространства (увеличение корневого раздела за счет `/home`) |
| **NetworkManager** | Настройка статических IP и DNS через `nmcli` |
| **xrdp / VNC** | Удаленный доступ к графическому интерфейсу (GUI) |

## 🚀 Развертывание

### 1. Настройка DNS (Bind9)

Установка и настройка зоны `example.com` (или `area57.test`):

```bash
sudo apt update
sudo apt install bind9 -y
```

Настройка файла /etc/bind/named.conf.local:
```conf

zone "area57.test" {
    type master;
    file "/etc/bind/db.area57.test";
};
```

Создание файла зоны /etc/bind/db.area57.test:
```conf

$TTL    604800
@       IN      SOA     london.area57.test. root.area57.test. (
                              2024120401 ; Serial
                                  604800 ; Refresh
                                   86400 ; Retry
                                 2419200 ; Expire
                                  604800 ) ; Negative Cache TTL
;
@       IN      NS      london.area57.test.
london  IN      A       192.168.15.220
berlin  IN      A       192.168.15.221
tokyo   IN      A       192.168.15.222
```

Проверка и перезапуск:
```bash

sudo named-checkconf
sudo named-checkzone area57.test /etc/bind/db.area57.test
sudo systemctl restart bind9
```

### 2. Настройка кэширующего DNS (Unbound)
```bash

sudo apt install unbound -y
```

Конфиг /etc/unbound/unbound.conf (пример):
```conf

server:
    interface: 0.0.0.0
    port: 53
    access-control: 192.168.15.0/24 allow
    access-control: 127.0.0.1 allow
    do-daemonize: yes
    username: unbound
    directory: "/var/lib/unbound"
    root-hints: "/etc/unbound/root.hints"
    hide-identity: yes
    hide-version: yes
    prefetch: yes
    cache-min-ttl: 300
    cache-max-ttl: 3600

forward-zone:
    name: "."
    forward-addr: 8.8.8.8
    forward-addr: 77.88.8.8
```

Загрузка корневых подсказок и проверка:
```bash

sudo curl -o /etc/unbound/root.hints https://www.internic.net/domain/named.cache
sudo unbound-checkconf
sudo systemctl restart unbound
```

### 3. Переразметка диска (LVM)

Если корневой раздел (/) заполнен, можно уменьшить /home и отдать место корню.

Внимание: Все действия выполняются с Live-CD/USB. Перед началом сделайте бэкап!
```bash

# Активируем LVM
sudo vgchange -ay

# Уменьшаем /home до 6 ГБ
sudo e2fsck -f /dev/mapper/debian--vg-home
sudo resize2fs /dev/mapper/debian--vg-home 6G
sudo lvreduce -L 6G /dev/mapper/debian--vg-home

# Расширяем корень на всё свободное место
sudo lvextend -l +100%FREE /dev/mapper/debian--vg-root
sudo e2fsck -f /dev/mapper/debian--vg-root
sudo resize2fs /dev/mapper/debian--vg-root
```

### 4. Удаленный доступ (xrdp)

Установка и настройка RDP для подключения к GUI:
```bash

sudo apt install xrdp -y
```

Настройка /etc/xrdp/startwm.sh (добавить перед test ...):
```bash

export XDGSESSIONTYPE=x11
export GDMSESSION=fly
startfly
```

Разрешение порта и перезапуск:
```bash

sudo ufw allow 3389/tcp
sudo systemctl restart xrdp
sudo systemctl enable xrdp
```

## 🔧 Troubleshooting
DNS не резолвит локальные имена

    Проверь, что зона загружена: sudo named-checkzone area57.test /etc/bind/db.area57.test.

    Убедись, что клиент использует правильный DNS-сервер (проверь /etc/resolv.conf или настройки NetworkManager).

    Проверь, что на DNS-сервере открыт порт 53 (TCP/UDP).

NetworkManager сбрасывает DNS

Если после перезагрузки настройки DNS сбрасываются, используй nmcli для жесткой привязки:
```bash

sudo nmcli connection modify "Wired connection 1" ipv4.dns "192.168.15.220"
sudo nmcli connection modify "Wired connection 1" ipv4.ignore-auto-dns yes
sudo nmcli connection down "Wired connection 1"
sudo nmcli connection up "Wired connection 1"
```

## 📁 Структура репозитория
```text

├── README.md
├── bind9/
│   ├── named.conf.local
│   └── db.area57.test
├── unbound/
│   └── unbound.conf
├── lvm/
│   └── resize.sh
├── network/
│   └── nmcli-setup.sh
└── rdp/
    └── startwm.sh
```

## 📄 Лицензия

MIT
