# Linux 4.19.325-cip137 для Xiaomi Pad 6 (`pipa`)

Исходники и сборочные скрипты для Xiaomi Pad 6 с HyperOS `OS2.0.16.0.UMZMIXM`. База — ветка `17-hyperos4` проекта `utziacre/android_kernel_xiaomi_pipa`, коммит [`667ffa9c8f822b14373aaa3ea9da8544a9119058`](https://github.com/utziacre/android_kernel_xiaomi_pipa/commit/667ffa9c8f822b14373aaa3ea9da8544a9119058). Для сравнения использовалась официальная ветка Xiaomi [`pipa-t-oss`](https://github.com/MiCode/Xiaomi_Kernel_OpenSource/tree/pipa-t-oss).

## Обновление CIP

В этой ветке к ядру для HyperOS 2 применена разница между официальными выпусками [v4.19.325-cip136](https://gitlab.com/cip-project/cip-kernel/linux-cip/-/tags/v4.19.325-cip136) и [v4.19.325-cip137](https://gitlab.com/cip-project/cip-kernel/linux-cip/-/tags/v4.19.325-cip137). База обновлена с `st20` до `st21`. Остались действующие настройки планировщика, драйвер камеры для планшета, профиль Wi-Fi QCA6390 и автозагрузка модулей.

## Сборка

Команды рассчитаны на Ubuntu 24.04 или Ubuntu 24.04 в WSL 2. Храните дерево ядра и каталог сборки в файловой системе Linux.

```bash
sudo apt update
sudo apt install git build-essential clang-18 llvm-18 lld-18 \
  binutils-aarch64-linux-gnu bc bison flex cpio kmod python3 \
  libssl-dev libelf-dev rsync device-tree-compiler
```

Запускайте сборку из корня ветки `pipa-hyperos2-cip137`:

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

## Результаты проверки

- HyperOS загрузилась до `sys.boot_completed=1`, SELinux работал в режиме Enforcing.
- Все десять модулей загрузились автоматически. Wi-Fi QCA6390 подключился к сохранённой сети и получил IPv4-адрес.
- С планшетным драйвером камера определяет четыре устройства, как на штатной HyperOS. В журнале ядра оба физических сенсора успешно проходят пробу.
- Появилась звуковая карта `kona-mtp-snd-card`. Тест AAudio передал 31 200 кадров на маршрут динамика. Физическую слышимость и подключение USB-накопителя с exFAT ещё предстоит проверить.

Правки ядра распространяются на условиях GPL-2.0. Файл [COPYING](COPYING) содержит текст лицензии исходного дерева. Свой `boot.img` и файлы штатной прошивки храните локально.
