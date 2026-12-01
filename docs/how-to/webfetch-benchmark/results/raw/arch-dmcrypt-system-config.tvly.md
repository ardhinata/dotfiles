# https://wiki.archlinux.org/title/Dm-crypt/System_configuration

* [Home](https://archlinux.org/)
* [Packages](https://archlinux.org/packages/)
* [Forums](https://bbs.archlinux.org/)
* [Wiki](https://wiki.archlinux.org/)
* [GitLab](https://gitlab.archlinux.org/archlinux)
* [Security](https://security.archlinux.org/)
* [AUR](https://aur.archlinux.org/)
* [Download](https://archlinux.org/download/)

[Jump to content](#bodyContent)

[**ArchWiki**](/title/Main_page)

[Search](/title/Special:Search "Search ArchWiki [f]")

## Contents

* [1 Unlocking in early userspace](#Unlocking_in_early_userspace)
  + [1.1 mkinitcpio](#mkinitcpio)
    - [1.1.1 Examples](#Examples)
  + [1.2 Kernel parameters](#Kernel_parameters)
    - [1.2.1 root](#root)
    - [1.2.2 resume](#resume)
    - [1.2.3 Using systemd-cryptsetup-generator](#Using_systemd-cryptsetup-generator)
      * [1.2.3.1 rd.luks.name / rd.luks.uuid](#rd.luks.name_/_rd.luks.uuid)
      * [1.2.3.2 rd.luks.key](#rd.luks.key)
      * [1.2.3.3 rd.luks.options](#rd.luks.options)
        + [1.2.3.3.1 Timeout](#Timeout)
        + [1.2.3.3.2 Password echo](#Password_echo)
        + [1.2.3.3.3 Trusted Platform Module and FIDO2 keys](#Trusted_Platform_Module_and_FIDO2_keys)
        + [1.2.3.3.4 Pinning a LUKS volume](#Pinning_a_LUKS_volume)
      * [1.2.3.4 rd.luks.data](#rd.luks.data)
      * [1.2.3.5 systemd-gpt-auto-generator](#systemd-gpt-auto-generator)
    - [1.2.4 Using encrypt hook](#Using_encrypt_hook)
      * [1.2.4.1 cryptdevice](#cryptdevice)
      * [1.2.4.2 cryptkey](#cryptkey)
      * [1.2.4.3 crypto](#crypto)
* [2 Unlocking in late userspace](#Unlocking_in_late_userspace)
  + [2.1 crypttab](#crypttab)
    - [2.1.1 Unlocking with a keyfile](#Unlocking_with_a_keyfile)
    - [2.1.2 Mounting a stacked blockdevice](#Mounting_a_stacked_blockdevice)
    - [2.1.3 Mounting on demand](#Mounting_on_demand)
    - [2.1.4 Non blocking mounting](#Non_blocking_mounting)
* [3 Troubleshooting](#Troubleshooting)
  + [3.1 System stuck on boot/password prompt does not show](#System_stuck_on_boot/password_prompt_does_not_show)
  + [3.2 Keyboard or keyfile on filesystem unavailable for unlocking](#Keyboard_or_keyfile_on_filesystem_unavailable_for_unlocking)
  + [3.3 Unresponsive file transfers](#Unresponsive_file_transfers)

# dm-crypt/System configuration

* [Español](https://wiki.archlinux.org/title/Dm-crypt_(Espa%C3%B1ol)/System_configuration_(Español) "Dm-crypt (Español)/System configuration – español")
* [Magyar](https://wiki.archlinux.org/title/Dm-crypt_(Magyar)/System_configuration_(Magyar) "Dm-crypt (Magyar)/System configuration – magyar")
* [日本語](https://wiki.archlinux.jp/index.php/dm-crypt/%E3%82%B7%E3%82%B9%E3%83%86%E3%83%A0%E8%A8%AD%E5%AE%9A "dm-crypt/システム設定 – 日本語")
* [Português](https://wiki.archlinux.org/title/Dm-crypt_(Portugu%C3%AAs)/System_configuration_(Português) "Dm-crypt (Português)/System configuration – português")
* [中文（简体）](https://wiki.archlinuxcn.org/wiki/Dm-crypt/%E7%B3%BB%E7%BB%9F%E9%85%8D%E7%BD%AE "Dm-crypt/系统配置 – 中文（简体）")

* [Page](/title/Dm-crypt/System_configuration "View the content page [c]")
* [Discussion](/title/Talk:Dm-crypt/System_configuration "Discussion about the content page [t]")

* [Read](/title/Dm-crypt/System_configuration)
* [View source](/index.php?title=Dm-crypt/System_configuration&action=edit "This page is protected.
  You can view its source [e]")
* [View history](/index.php?title=Dm-crypt/System_configuration&action=history "Past revisions of this page [h]")

Tools

Actions

* [Read](/title/Dm-crypt/System_configuration)
* [View source](/index.php?title=Dm-crypt/System_configuration&action=edit)
* [View history](/index.php?title=Dm-crypt/System_configuration&action=history)

General

* [What links here](/title/Special:WhatLinksHere/Dm-crypt/System_configuration "A list of all wiki pages that link here [j]")
* [Related changes](/title/Special:RecentChangesLinked/Dm-crypt/System_configuration "Recent changes in pages linked from this page [k]")
* [Printable version](javascript:print(); "Printable version of this page [p]")
* [Permanent link](/index.php?title=Dm-crypt/System_configuration&oldid=887567 "Permanent link to this revision of this page")
* [Page information](/index.php?title=Dm-crypt/System_configuration&action=info "More information about this page")

Appearance

From ArchWiki

< [Dm-crypt](/title/Dm-crypt "Dm-crypt")

![](/images/1/19/Tango-view-fullscreen.svg)**This article or section needs expansion.**

**Reason:** Aggregate here all the generic information on system configuration from the other sub-articles of [dm-crypt](/title/Dm-crypt "Dm-crypt"). (Discuss in [Talk:Dm-crypt/System configuration](https://wiki.archlinux.org/title/Talk:Dm-crypt/System_configuration))

**Tip**

* If in need to remotely unlock root or other early-boot filesystems (headless machine, distant servers...), follow the specific instructions from [dm-crypt/Specialties#Remote unlocking of root (or other) partition](/title/Dm-crypt/Specialties#Remote_unlocking_of_root_(or_other)_partition "Dm-crypt/Specialties").
* To ease inputting UUIDs, PARTUUIDs, etc. in configuration files, you can install and use a [text editor](/title/Text_editor "Text editor") that supports inserting command output (e.g. [nano](/title/Nano "Nano") with `Ctrl+t`, [Vim](/title/Vim "Vim") or [Neovim](/title/Neovim "Neovim") with `:read` or [mcedit](/title/Mcedit "Mcedit") with `Alt+u`) and pass it [the apropriate lsblk or blkid command](/title/Persistent_block_device_naming#Persistent_naming_methods "Persistent block device naming"). Alternatively, you can install a [terminal multiplexer](/title/List_of_applications/Utilities#Terminal_multiplexers "List of applications/Utilities") and use its copy and paste functionality.

## Unlocking in early userspace

Booting an encrypted root volume requires that the [initramfs](/title/Initramfs "Initramfs") contains the necessary tools for early userspace to unlock the volume. The instructions on what to unlock are typically passed via [kernel parameters](/title/Kernel_parameters "Kernel parameters").

The following sections describe how to configure mkinitcpio and list which kernel parameters are required.

### mkinitcpio

Depending on the particular scenarios, a subset of the following [mkinitcpio hooks](/title/Mkinitcpio#HOOKS "Mkinitcpio") will have to be enabled:

| systemd | busybox | Use case |
| --- | --- | --- |
| `sd-encrypt` | `encrypt` | Needed when the root partition is encrypted or when an encrypted partition needs to be mounted *before* the root partition. Not needed in other cases as system initialization scripts like `/etc/crypttab` already take care of unlocking other non-root partitions. This hook must be placed *after* the `udev` or `systemd` hook. |
| `sd-encrypt-opensc` | – | Extends the `sd-encrypt` hook to support unlocking LUKS volumes using [PKCS#11 tokens or smartcards](/title/Systemd-cryptenroll#PKCS#11_tokens_or_smartcards "Systemd-cryptenroll"). |
| `keyboard` | Needed to make keyboards work in early userspace. **Tip** For systems that are booted with different hardware configurations (e.g. laptops with external keyboard vs. internal keyboard or [headless systems](https://en.wikipedia.org/wiki/Headless_computer "wikipedia:Headless computer")), it is helpful to place this hook before `autodetect` in order to always include all keyboard drivers. Otherwise the external keyboard only works in early userspace if it was connected when creating the image. |
| `sd-vconsole` | `keymap` | Provides support for non-US keymaps for typing encryption passwords; it must come *before* the `encrypt` hook, otherwise you will need to enter your encryption password using the default US keymap. Set your keymap in `/etc/vconsole.conf`, see [Keyboard configuration in console#Persistent configuration](/title/Keyboard_configuration_in_console#Persistent_configuration "Keyboard configuration in console"). |
| `consolefont` | Loads an alternative console font in early userspace. Set your font in `/etc/vconsole.conf`, see [Linux console#Persistent configuration](/title/Linux_console#Persistent_configuration "Linux console"). |

[Other hooks](/title/Mkinitcpio#Common_hooks "Mkinitcpio") needed should be clear from other manual steps followed during the installation of the system.

**Note** Remember to [regenerate the initramfs](/title/Regenerate_the_initramfs "Regenerate the initramfs") after making any changes to `/etc/mkinitcpio.conf`.

#### Examples

A typical `/etc/mkinitcpio.conf` configuration using the `sd-encrypt` hook:

```
/etc/mkinitcpio.conf
```

```
... HOOKS=(base systemd autodetect microcode modconf kms keyboard sd-vconsole block sd-encrypt lvm2 filesystems fsck) ...
```

A configuration with busybox-based initramfs using the `encrypt` hook:

```
/etc/mkinitcpio.conf
```

```
... HOOKS=(base udev autodetect microcode modconf kms keyboard keymap consolefont block encrypt lvm2 filesystems fsck) ...
```

### Kernel parameters

The [kernel parameters](/title/Kernel_parameters "Kernel parameters") you need to specify depend on whether the `sd-encrypt` hook or the `encrypt` hook is being used. `root` and `resume` are specified the same way for both.

#### root

The `root=` parameter specifies the `device` of the actual (decrypted) root file system:

```
root=device 
```

* If the file system is formatted directly on the decrypted device file this will be `/dev/mapper/dmname`.
* If a LVM gets activated first and contains an [encrypted logical rootvolume](/title/Dm-crypt/Encrypting_an_entire_system#LUKS_on_LVM "Dm-crypt/Encrypting an entire system"), the above form applies as well.
* If the root file system is contained in a logical volume of a fully [encrypted LVM](/title/Encrypted_LVM "Encrypted LVM"), the device mapper for it will be in the general form of `root=/dev/volumegroup/logicalvolume`.

**Tip**

* The specification of the `root=` parameter can be omitted when using the `sd-encrypt` hook and [GPT partition automounting](/title/Systemd#GPT_partition_automounting "Systemd"). See [LUKS on a partition](/title/Dm-crypt/Encrypting_an_entire_system#Configuring_the_boot_loader "Dm-crypt/Encrypting an entire system").
* When using [GRUB](/title/GRUB "GRUB") and generating `grub.cfg` with *grub-mkconfig*, the `root=` parameter does not need to be specified manually. *grub-mkconfig* will determine the correct UUID of the decrypted root filesystem and add it to `grub.cfg` automatically.

#### resume

```
resume=device 
```

* `device` is the device file of the decrypted (swap) filesystem used for [suspend to disk](/title/Power_management/Suspend_and_hibernate#Hibernation "Power management/Suspend and hibernate"). If swap is on a separate partition, it will be in the form of `/dev/mapper/swap`. See also [dm-crypt/Swap encryption](/title/Dm-crypt/Swap_encryption "Dm-crypt/Swap encryption").

#### Using systemd-cryptsetup-generator

*systemd-cryptsetup-generator* is a [systemd](/title/Systemd "Systemd") unit generator that reads a subset of [kernel parameters](/title/Kernel_parameters "Kernel parameters"), and `/etc/crypttab`, for the purpose of unlocking encrypted devices. See the [systemd-cryptsetup-generator(8)](https://man.archlinux.org/man/systemd-cryptsetup-generator.8) man page for more details about it and all options it supports.

*systemd-cryptsetup-generator* is run during the [initramfs stage](/title/Arch_boot_process#Early_userspace "Arch boot process") when using the `sd-encrypt` [mkinitcpio hook](/title/Mkinitcpio#HOOKS "Mkinitcpio") or the `systemd` [dracut module](/title/Dracut#dracut_modules "Dracut"). [Booster](/title/Booster "Booster") supports most of the options, but it does not rely on *systemd-cryptsetup-generator* and instead uses its own parser, so compatibility may vary.

In what follows, we describe some of the [kernel parameters](/title/Kernel_parameters "Kernel parameters") that *systemd-cryptsetup-generator* interprets.

**Tip**

* `/etc/crypttab` entries with `x-initrd.attach` in the fourth field will be added to the initramfs' `/etc/crypttab`. This allows specifying devices that need to be unlocked in early userspace (i.e. the initramfs phase). See <#crypttab> for the syntax. If no `/etc/crypttab` entries with the `x-initrd.attach` option exist, the unlockable devices will need to be specified via kernel parameters listed below.
* `/etc/crypttab` is not limited to using only UUID unlike `rd.luks`. You can use any of the [persistent block device naming methods](/title/Persistent_block_device_naming#Persistent_naming_methods "Persistent block device naming").
* If all the prerequisites of [systemd#GPT partition automounting](/title/Systemd#GPT_partition_automounting "Systemd") are met, you can avoid hardcoding the root block device identifier (e.g. UUID, PARTUUID, etc.) in `/etc/crypttab` by using [/dev/disk/by-designator/](/title/Persistent_block_device_naming#by-designator_and_gpt-auto "Persistent block device naming") symlinks instead. See <#systemd-gpt-auto-generator>.
* Passwords entered during boot are cached in the kernel keyring by [systemd-cryptsetup(8)](https://man.archlinux.org/man/systemd-cryptsetup.8), so if multiple devices can be unlocked with the same password (this includes devices in [crypttab](#crypttab) that are unlocked after boot), then you will only need to input each password once.

**Note**

* All of the `rd.luks` parameters can be specified multiple times to unlock multiple LUKS encrypted volumes.
* The `rd.luks` parameters only support unlocking LUKS devices. To unlock a plain dm-crypt device, you must specify it in `/etc/crypttab` (with the `x-initrd.attach` option in the fourth field, so that it is unlocked in the initramfs stage). See <#crypttab> for the syntax.
* Remember to [regenerate the initramfs](/title/Regenerate_the_initramfs "Regenerate the initramfs") after making any changes to entries in `/etc/crypttab` that have the `x-initrd.attach` option.

**Warning** If you are using `/etc/crypttab` together with `luks.*` or `rd.luks.*` parameters, only those devices specified on the kernel command line will be activated and you will see `Not creating device 'devicename' because it was not specified on the kernel command line.`. This is because the `luks.*` or `rd.luks.*` parameters control which devices from the crypttab get activated. To activate all devices in `/etc/crypttab` do not specify any `luks.*` or `rd.luks.*` parameters.

##### rd.luks.name / rd.luks.uuid

Two separate kernel parameters exist to unlock LUKS devices at boot.

Be aware to reference the LUKS container [UUID](/title/UUID "UUID"), not the [PARTUUID](/title/PARTUUID "PARTUUID"), and not the UUID of the unlocked/mapped file system.

```
rd.luks.name=XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX=name 
```

Specifies the UUID of the LUKS partition to open, and assigns an explicit *name* to the unlocked/mapped device (e.g. `/dev/mapper/name`).

```
rd.luks.uuid=XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX 
```

Specifies only the UUID of the LUKS partition to open. No device name is provided. The mapped device name is automatically derived from the UUID and the device will be located at `/dev/mapper/luks-XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX`

**Tip** Use either `rd.luks.name` or `rd.luks.uuid`, not both.

##### rd.luks.key

Specify the location of a password file used to decrypt the device specified by its UUID. There is no default location like there is with the `encrypt` hook parameter `cryptkey`.

If the keyfile is [included in the initramfs](/title/Mkinitcpio#BINARIES_and_FILES "Mkinitcpio"):

```
rd.luks.key=XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX=/path/to/keyfile 
```

or

```
rd.luks.key=/path/to/keyfile 
```

**Tip** The whole `rd.luks.key` parameter can be omitted if the keyfile is included as `/etc/cryptsetup-keys.d/name.key`.

If the keyfile is on another device:

```
rd.luks.key=XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX=/path/to/keyfile:UUID=ZZZZZZZZ-ZZZZ-ZZZZ-ZZZZ-ZZZZZZZZZZZZ 
```

Replace `UUID=ZZZZZZZZ-ZZZZ-ZZZZ-ZZZZ-ZZZZZZZZZZZZ` with the identifier of the device on which the keyfile is located.

**Warning**

* If the type of file system is different than your root file system, you must [include the kernel module for it in the initramfs](/title/Mkinitcpio#MODULES "Mkinitcpio").
* `rd.luks.key` with a keyfile on another device by default does not fallback to asking for a password if the device is not available. To fallback to a password prompt, specify the `keyfile-timeout=` option in `rd.luks.options`. E.g. for a 10 second timeout:

  ```
  rd.luks.options=XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX=keyfile-timeout=10s
  ```

**Note** The volume containing the keyfile does not get unmounted during boot. See [systemd issue 28021](https://github.com/systemd/systemd/issues/28021).

##### rd.luks.options

```
rd.luks.options=XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX=options 
```

or

```
rd.luks.options=options 
```

Set options for the device specified by it UUID or, if not specified, for all UUIDs not specified elsewhere (e.g., crypttab).

This parameter is the analogue of [crypttab's](#crypttab) options field. The format is the same—options are separated by commas, options with values are specified using `option=value`. This is roughly equivalent to the third parameter of `encrypt`'s `cryptdevice`.

For example:

```
rd.luks.options=timeout=10s,discard,password-echo=no,tries=1 
```

###### Timeout

There are two options that affect the timeout for entering the password during boot:

* `rd.luks.options=timeout=mytimeout` specifies the timeout for querying for a password
* `rootflags=x-systemd.device-timeout=mytimeout` specifies how long systemd should wait for the rootfs device to show up before giving up (defaults to 90 seconds)

If you want to disable the timeout altogether, then set both timeouts to zero:

```
rd.luks.options=timeout=0 rootflags=x-systemd.device-timeout=0 
```

###### Password echo

When the user is typing the password, *systemd-cryptsetup* by default outputs asterisks (`*`) for each typed character. This is unlike the `encrypt` hook, which does not output anything. To silence the output, set the `password-echo=no` option:

```
rd.luks.options=password-echo=no 
```

###### Trusted Platform Module and FIDO2 keys

If a [TPM2](/title/TPM "TPM") chip is available in your system, or you use FIDO2-compatible security key, you can use it to automatically unlock your volume instead of using a password or a keyfile.

In addition to `rd.luks.uuid` or `rd.luks.name`, set:

* for TPM2 chip: `rd.luks.options=XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX=tpm2-device=auto`
* for FIDO2 key: `rd.luks.options=XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX=fido2-device=auto`

Alternatively, using `/etc/crypttab`:

```
/etc/crypttab
```

```
root UUID=XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX none x-initrd.attach,tpm2-device=auto
```

Here the encrypted volume is mounted under the name `root` (appearing in `/dev/mapper/root`), mounted via the UUID of the storage device, with no password, and retrieving the key from the TPM2 device.

Note that `none` or `-` must be provided in the password field order for the TPM2 device to be used, otherwise the value given will be used as a password or key, and if it does not work it will ask you to type in the passkey during boot without attempting to load the key from the TPM2 device.

If specifying the device via UUID as shown above, ensure it is that of the underlying (encrypted) storage device, not the UUID of the decrypted volume that is specified elsewhere as the root filesystem.

###### Pinning a LUKS volume

It is possible to pin the expected hash of a LUKS volume key in the crypttab configuration using the `fixate-volume-key=` option. This option allows you to specify the expected volume key hash and prevents the system from attaching the volume if the hash does not match. The expected hash corresponds to the digest measured in the SHA256 PCR bank of the TPM2 when the `tpm2-measure-pcr=yes` option is used.

This feature helps defend against rogue operating systems that could use copied metadata (such as partition UUIDs) from the real root filesystem to impersonate the original partition. For optimal security, this option should be used in conjunction with a signed [unified kernel image](/title/Unified_kernel_image "Unified kernel image").

To determine the expected hash value for the `fixate-volume-key=` option:

1. Enable `tpm2-measure-pcr=yes`.
2. Reboot the system.
3. Run the following command to retrieve the hash value:

```
# grep volume-key /run/log/systemd/tpm2-measure.log | jq -r --seq '.digests[].digest' 
```

The resulting option in the kernel command line will typically look like this:

```
rd.luks.options=XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX=tpm2-device=auto,tpm2-measure-pcr=yes,fixate-volume-key=YYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYY 
```

Alternatively, using `/etc/crypttab`:

```
/etc/crypttab
```

```
root UUID=XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX none x-initrd.attach,tpm2-device=auto,tpm2-measure-pcr=yes,fixate-volume-key=YYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYY
```

##### rd.luks.data

When using a detached LUKS header, specify the block device with the encrypted data. Must be used together with `rd.luks.options` to specify the header file location.

See [dm-crypt/Specialties#Encrypted system using a detached LUKS header](/title/Dm-crypt/Specialties#Encrypted_system_using_a_detached_LUKS_header "Dm-crypt/Specialties") for details and instructions.

##### systemd-gpt-auto-generator

If all the prerequisites of [systemd#GPT partition automounting](/title/Systemd#GPT_partition_automounting "Systemd") are met, you can avoid specifying any `rd.luks` kernel parameters. *systemd-cryptsetup-generator* will automatically try to unlock the LUKS-encrypted root partition.

To persistently reference discovered partitions in configuration files, use the identifiers from [Persistent block device naming#by-designator and gpt-auto](/title/Persistent_block_device_naming#by-designator_and_gpt-auto "Persistent block device naming"). If you want to specify crypttab options for the root partition, use `/dev/disk/by-designator/root-luks` as the device in `/etc/crypttab`. For example, `/etc/crypttab` without kernel options and no password:

```
/etc/crypttab
```

```
root /dev/disk/by-designator/root-luks none x-initrd.attach,tpm2-device=auto,fido2-device=auto
```

#### Using encrypt hook

**Note** Compared to the [sd-encrypt](/title/Sd-encrypt "Sd-encrypt") hook, the `encrypt` hook does not support:

* Unlocking [multiple encrypted disks](/title/Dm-crypt/Specialties#The_encrypt_hook_and_multiple_disks "Dm-crypt/Specialties") ([archlinux/mkinitcpio/mkinitcpio#231](https://gitlab.archlinux.org/archlinux/mkinitcpio/mkinitcpio/-/issues/231)). Only **one** device can be unlocked in the initramfs.
* Using a [detached LUKS header](/title/Dm-crypt/Specialties#Encrypted_system_using_a_detached_LUKS_header "Dm-crypt/Specialties") ([archlinux/mkinitcpio/mkinitcpio#234](https://gitlab.archlinux.org/archlinux/mkinitcpio/mkinitcpio/-/issues/234)).
* Setting additional options that are supported by [crypttab](#crypttab).
* Specifying encrypted volumes in `/etc/crypttab` with `x-initrd.attach` and uses different kernel parameters ([archlinux/mkinitcpio/mkinitcpio#233](https://gitlab.archlinux.org/archlinux/mkinitcpio/mkinitcpio/-/issues/233)).

##### cryptdevice

This specifies the device containing the encrypted root on a cold boot. It is parsed by the `encrypt` hook to identify which device contains the encrypted system:

```
cryptdevice=device:dmname:options 
```

* `device` is the path to the device backing the encrypted device. [Usage of persistent block device naming](/title/Persistent_block_device_naming#Kernel_parameters "Persistent block device naming") is strongly recommended.
* `dmname` is the **d**evice-**m**apper name given to the device after decryption, which will be available as `/dev/mapper/dmname`.
* `options` (optional) are comma separated options, e.g. for TRIM support. If no options are required, omit this parameter (use `cryptdevice=device:dmname`).
* If a LVM contains the [encrypted root](/title/Dm-crypt/Encrypting_an_entire_system#LUKS_on_LVM "Dm-crypt/Encrypting an entire system"), the LVM gets activated first and the volume group containing the logical volume of the encrypted root serves as *device*. It is then followed by the respective volume group to be mapped to root. The parameter follows the form of `cryptdevice=/dev/vgname/lvname:dmname`.

**Tip** One may want to [enable Discard/TRIM support](/title/Dm-crypt/Specialties#Discard/TRIM_support_for_solid_state_drives_(SSD) "Dm-crypt/Specialties") for solid state drives (SSD).

##### cryptkey

**Tip** If a passphrase is to be used, the `cryptkey=` parameter does not need to be specified manually. You will then be prompted to enter the passphrase upon boot.

This parameter specifies the location of a keyfile and is required by the `encrypt` hook for reading such a keyfile to unlock the `cryptdevice` (unless a key is in the default location, see below). It can have three parameter sets, depending on whether the keyfile exists as a file in a particular device, a bitstream starting on a specific location, or a file in the initramfs.

For a file in a device the format is:

```
cryptkey=device:fstype:path 
```

* `device` is the raw block device where the key exists. Usage of [persistent block device naming](/title/Persistent_block_device_naming "Persistent block device naming") is strongly recommended.
* `fstype` is the filesystem type of `device` (or auto).
* `path` is the absolute path of the keyfile within the device.

Example: `cryptkey=LABEL=usbstick:vfat:/secretkey`

For a bitstream on a device the key's location is specified with the following:

```
cryptkey=device:offset:size 
```

where the offset and size are in bytes. For example:

```
cryptkey=UUID=ZZZZZZZZ-ZZZZ-ZZZZ-ZZZZ-ZZZZZZZZZZZZ:0:512 
```

reads a 512 byte keyfile starting at the beginning of the device.

**Tip** If the device path you want to access contains the character `:`, you have to escape it with a backslash `\`. In that case the cryptkey parameter would be as follows: `cryptkey=/dev/disk/by-id/usb-123456-0\:0:0:512` for a USB key with the ID `usb-123456-0:0`.

For a file [included](/title/Mkinitcpio#BINARIES_and_FILES "Mkinitcpio") in the initramfs the format is:

```
cryptkey=rootfs:path 
```

Example: `cryptkey=rootfs:/secretkey`

**Note** If `cryptkey` is not specified, it defaults to `/crypto_keyfile.bin` (in the initramfs).[[1]](https://gitlab.archlinux.org/archlinux/mkinitcpio/mkinitcpio/-/blob/master/hooks/encrypt#L10)

See also [dm-crypt/Device encryption#Keyfiles](/title/Dm-crypt/Device_encryption#Keyfiles "Dm-crypt/Device encryption").

##### crypto

This parameter is specific to pass *dm-crypt* plain mode options to the `encrypt` hook.

It takes the form

```
crypto=hash:cipher:keysize:offset:skip 
```

The arguments relate directly to the *cryptsetup* options. See [dm-crypt/Device encryption#Encryption options for plain mode](/title/Dm-crypt/Device_encryption#Encryption_options_for_plain_mode "Dm-crypt/Device encryption").

For a disk encrypted with just *plain* default options, the `crypto` arguments must be specified, but each entry can be left blank:

```
crypto=:::: 
```

A specific example of arguments is

```
crypto=sha512:twofish-xts-plain64:512:0: 
```

## Unlocking in late userspace

### crypttab

![](/images/5/53/Tango-edit-clear.svg)**This article or section needs language, wiki syntax or style improvements. See [Help:Style](/title/Help:Style "Help:Style") for reference.**

**Reason:** Make this a top level section, since `/etc/crypttab` can be used for unlocking in both early and late userspace (except when using a busybox-based initramfs). (Discuss in [Talk:Dm-crypt/System configuration](https://wiki.archlinux.org/title/Talk:Dm-crypt/System_configuration))

The `/etc/crypttab` (encrypted device table) file is similar to the [fstab](/title/Fstab "Fstab") file and contains a list of encrypted devices to be unlocked during system boot up. This file is read by [systemd-cryptsetup-generator(8)](https://man.archlinux.org/man/systemd-cryptsetup-generator.8) to automatically unlock encrypted devices on boot.

`/etc/crypttab` is read *before* `/etc/fstab`, so that encrypted devices can be unlocked before the file system inside is mounted.

**Note**

* `/etc/crypttab` is read *after* the system has booted up, therefore it is not a replacement for [unlocking encrypted partitions in early userspace](#Unlocking_in_early_userspace), e.g. in the case of [encrypting the root partition](/title/Dm-crypt/Encrypting_an_entire_system "Dm-crypt/Encrypting an entire system").
* `/etc/crypttab` entries with `x-initrd.attach` in the fourth field will be added to the initramfs' `/etc/crypttab`. This allows specifying devices (e.g. an encrypted root device) that need to be unlocked in early userspace (i.e. the initramfs phase). This is supported [mkinitcpio](/title/Mkinitcpio "Mkinitcpio")'s `sd-encrypt` hook, [dracut](/title/Dracut "Dracut") and [Booster](/title/Booster "Booster").

See [crypttab(5)](https://man.archlinux.org/man/crypttab.5) for details, read below for some examples, and the [#Mounting at boot time](#Mounting_at_boot_time) section for instructions on how to use UUIDs to mount an encrypted device.

**Warning**

* If the `nofail` option is specified, the password entry screen may disappear while typing the password. `nofail` should therefore only be used together with keyfiles.
* For [dm-crypt plain mode](/title/Dm-crypt/Device_encryption#Encryption_options_for_plain_mode "Dm-crypt/Device encryption") devices, the `plain` option must be explicitly set to force [systemd-cryptsetup(8)](https://man.archlinux.org/man/systemd-cryptsetup.8) to recognize them. See [systemd issue 442](https://github.com/systemd/systemd/issues/442).

```
/etc/crypttab
```

```
# Example crypttab file. Fields are: name, underlying device, passphrase, cryptsetup options. # Mount /dev/lvm/swap re-encrypting it with a fresh key each reboot swap /dev/lvm/swap /dev/urandom swap,cipher=aes-xts-plain64,size=256,sector-size=4096 # Mount /dev/lvm/tmp as /dev/mapper/tmp using plain dm-crypt with a random passphrase, making its contents unrecoverable after it is dismounted. tmp /dev/lvm/tmp /dev/urandom tmp,cipher=aes-xts-plain64,size=256 # Mount /dev/lvm/home as /dev/mapper/home using LUKS, and prompt for the passphrase at boot time. home /dev/lvm/home # Mount /dev/disk/by-uuid/xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx as /dev/mapper/externaldrive using LUKS, with a passphrase timeout of 180 seconds to allow for plugging it in. externaldrive UUID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx none timeout=180 # Unlock /dev/disk/by-partuuid/xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx using the only available TPM, naming it myvolume myvolume PARTUUID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx none tpm2-device=auto
```

To test your crypttab immediately after editing it, reload the systemd manager configuration with a [daemon-reload](/title/Daemon-reload "Daemon-reload") and [start](/title/Start "Start") the newly generated `systemd-cryptsetup@name.service`.

```
# cryptsetup status name
```

```
/dev/mapper/name is active. type: ... cipher: ... keysize: ... bits key location: ... device: /dev/sdxN sector size: ... offset: ... sectors size: ... sectors mode: ... flags: ...
```

For more on `systemd-cryptsetup@name.service`, see [#Mounting on demand](#Mounting_on_demand).

**Tip**

* If you use GPT and specific partition type UUIDs, you can avoid using crypttab and fstab for some mount points with systemd. For more information, see [systemd#GPT partition automounting](/title/Systemd#GPT_partition_automounting "Systemd").
* Passwords entered in the password prompt are cached in the kernel keyring by [systemd-cryptsetup(8)](https://man.archlinux.org/man/systemd-cryptsetup.8) (when [using the sd-encrypt hook](#Using_systemd-cryptsetup-generator), this also includes passwords entered in the initramfs stage). If a device in `crypttab` uses a previously entered password, the third parameter can be set to `none` and the cached password will be automatically used. If it is not cached or using the `encrypt` hook, the password will be prompted for.

**Note** Keep in mind that the `timeout` option in `crypttab` only determines the amount of time allowed for *entering the password* of the encrypted device. In addition, [systemd](/title/Systemd "Systemd") also has a default timeout which determines the amount of time allowed for *the device to be available* (defaulting to 90 seconds), which is independent of the password timer. In consequence, even when the `timeout` option in `crypttab` is set to a value larger than 90 seconds (or it is at its default value of 0, meaning unlimited time), *systemd* will still only wait a maximum of 90 seconds for the device to be unlocked. In order to change the time *systemd* will wait for a device to be available, the option `x-systemd.device-timeout` (see [systemd.mount(5)](https://man.archlinux.org/man/systemd.mount.5)) can be set in [fstab](/title/Fstab "Fstab") for said device. It is probably desired, then, that the amount of time of the `timeout` option in `crypttab` is equal to the amount of time of the `x-systemd.device-timeout` option in `fstab` for each device mounted at boot time.

#### Unlocking with a keyfile

If the [keyfile](/title/Dm-crypt/Device_encryption#Keyfiles "Dm-crypt/Device encryption") for a secondary file system is itself stored inside an encrypted root, it is safe while the system is powered off and can be sourced to automatically unlock the mount during with boot via [crypttab](#crypttab). For example, unlock a crypt specified by [UUID](/title/UUID "UUID"):

```
/etc/crypttab
```

```
home-crypt UUID=XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX /etc/cryptsetup-keys.d/home-crypt.key
```

**Tip**

* If a keyfile is not specified, [systemd-cryptsetup(8)](https://man.archlinux.org/man/systemd-cryptsetup.8) will automatically try to load it from `/etc/cryptsetup-keys.d/name.key` and `/run/cryptsetup-keys.d/name.key`. See [crypttab(5)](https://man.archlinux.org/man/crypttab.5).
* If you prefer to use a `--plain` mode blockdevice, the encryption options necessary to unlock it are specified in `/etc/crypttab`. Take care to apply the systemd workaround mentioned in [crypttab](#crypttab) in this case.

Then use the device mapper's name (defined in `/etc/crypttab`) to make an entry in `/etc/fstab`:

```
/etc/fstab
```

```
/dev/mapper/home-crypt /home ext4 defaults 0 2 
```

Since `/dev/mapper/home-crypt` already is the result of a unique partition mapping, there is no need to specify a UUID for it. In any case, the mapper with the filesystem will have a different UUID than the partition it is encrypted in.

#### Mounting a stacked blockdevice

The systemd generators also automatically process stacked block devices at boot.

For example, you can create a [RAID](/title/RAID "RAID") setup, use cryptsetup on it and create an [LVM](/title/LVM "LVM") logical volume with respective filesystem inside the encrypted block device. A resulting:

```
$ lsblk -f
```

```
─sdXX linux_raid_member │ └─md0 crypto_LUKS │ └─cryptedbackup LVM2_member │ └─vgraid-lvraid ext4 /mnt/backup └─sdYY linux_raid_member └─md0 crypto_LUKS └─cryptedbackup LVM2_member └─vgraid-lvraid ext4 /mnt/backup 
```

will ask for the passphrase and mount automatically at boot.

Given you specify the correct corresponding crypttab (e.g. UUID for the `crypto_LUKS` device) and fstab (`/dev/vgraid/lvraid`) entries, there is no need to add additional mkinitcpio hooks/configuration, because `/etc/crypttab` processing applies to non-root mounts only. One exception is when the `mdadm_udev` hook is used *already* (e.g. for the root device). In this case `/etc/madadm.conf` and the initramfs need updating to achieve the correct root raid is picked first.

#### Mounting on demand

Instead of using

```
# cryptsetup open UUID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx externaldrive 
```

you can assign a [LABEL](/title/LABEL "LABEL") to a LUKS2 device and open it

```
# cryptsetup config /dev/sdxY --label='externaldrive' # cryptsetup open /dev/disk/by-label/externaldrive external 
```

Alternatively, for LUKS1 and LUKS2 devices, you can [start](/title/Start "Start") `systemd-cryptsetup@externaldrive.service` when you have an entry as follows in your `/etc/crypttab`:

```
/etc/crypttab
```

```
external UUID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx none noauto
```

That way you do not need to remember the exact crypttab options. It will prompt you for the passphrase if needed.

The corresponding unit file is generated automatically by [systemd-cryptsetup-generator(8)](https://man.archlinux.org/man/systemd-cryptsetup-generator.8). You can list all generated unit files using:

```
$ systemctl list-unit-files | grep systemd-cryptsetup 
```

#### Non blocking mounting

When secondary devices are defined in crypttab without being required for the boot process, the default options will have the cryptsetup service wait for them to be unlocked before the boot process can continue. The `nofail` option will avoid this by removing `Before=cryptsetup.target` from the mount service of the specified device. This may be used when devices are unlocked using keyfiles, as without this option the boot process will be delayed by several seconds until the unlock process has finished.

```
/etc/crypttab
```

```
data UUID=d0d0d110-0a71-4ed6-936a-304969ea36af /etc/cryptsetup-keys.d/data.key nofail 
```

### System stuck on boot/password prompt does not show

If you are using [Plymouth](/title/Plymouth "Plymouth"), make sure to use the correct modules (see [Plymouth#mkinitcpio](/title/Plymouth#mkinitcpio "Plymouth")) or disable it. Otherwise, Plymouth will swallow the password prompt, making a system boot impossible.

### Keyboard or keyfile on filesystem unavailable for unlocking

If you unlock the LUKS device with a keyboard or a keyfile on a filesystem that is not present when generating the initramfs, you might need to add the corresponding modules to the `MODULES` array of mkinitcpio. This might also be needed when the keyboard is connected through a USB hub. See [mkinitcpio#MODULES](/title/Mkinitcpio#MODULES "Mkinitcpio") for more information on this issue and [Minimal initramfs#Sorting out modules](/title/Minimal_initramfs#Sorting_out_modules "Minimal initramfs") as a starting point for potential keyboard and filesystem module names to be added.

In general, for keyboards that are not connected to the PC at initramfs generation time, you need to place the `keyboard` hook before the `autodetect` hook or only the parts necessary for the currently connected hardware are kept, see [mkinitcpio#Common hooks](/title/Mkinitcpio#Common_hooks "Mkinitcpio").

### Unresponsive file transfers

Copying large files to encrypted HDD disks may result in unresponsive transfer process. The root cause of the issue are the working queues of dm-crypt, which can be filled in very rapid bursts that exceed the writing speed of the encrypted physical device. A responsive I/O scheduler will not help because the working queues of dm-crypt are implemented as separate buffers before the rest of I/O stack. The issue can be mitigated by [disabling the working queues](/title/Dm-crypt/Specialties#Disable_workqueue_for_increased_solid_state_drive_(SSD)_performance "Dm-crypt/Specialties").

Retrieved from "<https://wiki.archlinux.org/index.php?title=Dm-crypt/System_configuration&oldid=887567>"

[Category](/title/Special:Categories "Special:Categories"):

* [Data-at-rest encryption](/title/Category:Data-at-rest_encryption "Category:Data-at-rest encryption")

Hidden categories:

* [Pages or sections flagged with Template:Expansion](/title/Category:Pages_or_sections_flagged_with_Template:Expansion "Category:Pages or sections flagged with Template:Expansion")
* [Pages or sections flagged with Template:Style](/title/Category:Pages_or_sections_flagged_with_Template:Style "Category:Pages or sections flagged with Template:Style")

dm-crypt/System configuration

[Add topic](#)

