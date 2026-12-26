# Linux 4.19.325 для Xiaomi Pad 6 (`pipa`)

Исходники и сборочные скрипты для Xiaomi Pad 6 с HyperOS `OS2.0.16.0.UMZMIXM`. База — ветка `17-hyperos4` проекта `utziacre/android_kernel_xiaomi_pipa`, коммит [`667ffa9c8f822b14373aaa3ea9da8544a9119058`](https://github.com/utziacre/android_kernel_xiaomi_pipa/commit/667ffa9c8f822b14373aaa3ea9da8544a9119058). Для сравнения использовалась официальная ветка Xiaomi [`pipa-t-oss`](https://github.com/MiCode/Xiaomi_Kernel_OpenSource/tree/pipa-t-oss).

## Отличия от штатного ядра HyperOS

База сравнения — глобальная HyperOS `OS2.0.16.0.UMZMIXM` на Android 14 со штатным ядром `4.19.157-perf-g240e1d0a5f52`.

| Что | Штатная HyperOS | Эта сборка |
| --- | --- | --- |
| Ядро | Linux 4.19.157, сборка Xiaomi | Linux 4.19.325 с патчами сопровождения CIP для ветки 4.19 |
| Модули | Готовые модули Xiaomi для ABI штатного ядра | Десять модулей собраны вместе с ядром. Упаковщик сверяет ABI по `Module.symvers` и добавляет автозагрузку в ramdisk через уже установленный Magisk |
| Камера и перо | Драйверы штатной прошивки | Выбран планшетный драйвер камеры `camera-xiaomi-tablet`. Сохранён драйвер Novatek NT36532 для сенсорного экрана и стилуса |
| Wi-Fi, exFAT и звук | Штатные драйверы и модули | Wi-Fi QCA6390 и exFAT собраны как `wlan.ko` и `exfat.ko`. Аудиостек Qualcomm и драйверы усилителей встроены в ядро |

В сборке применены правки конфигурации и совместимости для ARM64 Clang 18. Отладочная трассировка Adreno CoreSight отключена. Полный PREEMPT_RT выключен. В проверенной установке менялся только `boot_a`. Использовались штатные `vendor_boot`, `dtbo` и системные разделы HyperOS.

## Ветки

- [CIP 136 / st20](https://github.com/livedten/android_kernel_xiaomi_pipa/tree/pipa-hyperos2-4.19.325) — основная ветка и версия, проверенная после постоянной установки.
- [CIP 137 / st21](https://github.com/livedten/android_kernel_xiaomi_pipa/tree/pipa-hyperos2-cip137) — обновление официальных патчей CIP, проверенное разовой загрузкой через `fastboot boot`.

## Сборка

Команды рассчитаны на Ubuntu 24.04 или Ubuntu 24.04 в WSL 2. Храните дерево ядра и каталог сборки в файловой системе Linux.

```bash
sudo apt update
sudo apt install git build-essential clang-18 llvm-18 lld-18 \
  binutils-aarch64-linux-gnu bc bison flex cpio kmod python3 \
  libssl-dev libelf-dev rsync device-tree-compiler
```

Запускайте сборку из корня ветки `pipa-hyperos2-4.19.325`:

```bash
bash pipa-build/scripts/build.sh "$PWD" "$HOME/build/pipa-4.19.325"
```

[Патч относительно базового коммита](pipa-build/patches/pipa-4.19.325.patch) доступен для переноса в отдельное дерево.

Результат включает `arch/arm64/boot/Image`, `Module.symvers` и десять `.ko`. Сборка использует `pipa_stock_defconfig`, поддержку QCA6390, модуль exFAT и ARM64 Clang 18. Ядро собрано без KernelSU. Патч устраняет ошибки компиляции и линковки, включает профиль `pipa` и планшетный драйвер камеры, отключает отладочную трассировку Adreno CoreSight.

## Разовая загрузка

Для сборки тестового образа нужен собственный дамп активного boot-раздела с заголовком v3 и ramdisk, уже пропатченным Magisk. Скрипт переносит ramdisk из этого файла, добавляет автозагрузку собранных модулей через существующий контекст Magisk и проверяет версии символов модулей. Он создаёт новый файл на ПК.

```bash
python3 pipa-build/scripts/repack-test-boot.py /path/to/your/boot.img \
  "$HOME/build/pipa-4.19.325" "$HOME/build/pipa-4.19.325-test.img"
```

На разблокированном `pipa` тест проводился через `fastboot boot` из RAM. Перед тестом сохраните исходный boot-раздел. Обычная перезагрузка после такого теста вернёт ядро, записанное в активном слоте.

## Результаты проверки CIP 136

- После записи в `boot_a` и обычной перезагрузки HyperOS дошла до `sys.boot_completed=1`. SELinux работал в режиме Enforcing.
- Все десять модулей загрузились автоматически. Wi-Fi QCA6390 подключился к сохранённой сети и получил IPv4-адрес. Android определил зарядку по USB.
- Android обнаружил четыре камеры, как на штатной HyperOS. Планшетный драйвер определил оба физических сенсора. Работа камер в приложении подтверждена.
- Появилась звуковая карта `kona-mtp-snd-card`. Тест AAudio передал 31 200 кадров на маршрут динамика.
- Android зарегистрировал стилус `NVTCapacitivePen` и распознал диапазоны давления и наклона. Для exFAT проверены загрузка модуля и регистрация файловой системы.

Слышимость звука, ввод физическим пером и чтение USB-накопителя exFAT отдельно не проверяли.

Правки ядра распространяются на условиях GPL-2.0. Лицензия исходного дерева указана в [COPYING](COPYING). Свой `boot.img` и файлы штатной прошивки храните локально.
