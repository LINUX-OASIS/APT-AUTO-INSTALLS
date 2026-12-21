## Windows VHD(x) Booting with Ventoy

Ventoy supports booting Windows virtual hard disk images (`.vhd` and `.vhdx`) containing Windows 7 or later through its **Windows VHD Boot Plugin**. Both Legacy BIOS and UEFI boot modes are supported, as well as fixed-size and dynamically expanding VHD(x) images.

### 1. Download the Windows VHD Boot Plugin

1. Download `ventoy_vhdboot.img` from the official Ventoy VHD ISO releases repository:

   https://github.com/ventoy/vhdiso/releases

2. Select the appropriate version of `ventoy_vhdboot.img`. Multiple versions are provided because certain versions of Windows Boot Manager (`bootmgr`) may have compatibility issues.

### 2. Install the Plugin

1. Connect your Ventoy USB drive.
2. Open the main Ventoy data partition (the partition containing your ISO files).
3. Create a directory named `ventoy` in the root of that partition if it does not already exist.
4. Copy `ventoy_vhdboot.img` into the newly created directory.

The resulting directory structure should look like this:

    Ventoy/
    ├── ISO/
    │   └── Windows.iso
    ├── VHD/
    │   └── Windows.vhdx
    └── ventoy/
        └── ventoy_vhdboot.img

**IMPORTANT:** The plugin image must be placed in the `ventoy` directory on the main Ventoy data partition. Do NOT place it in the small 32 MB `VTOYEFI` partition.

### 3. Prepare Your Windows VHD(x) Image

1. Copy your Windows `.vhd` or `.vhdx` image to the Ventoy USB drive.
2. Make sure the image contains a properly installed and bootable Windows operating system.
3. If possible, test the VHD(x) image using the traditional Windows VHD boot method before attempting to boot it through Ventoy.

**Filesystem compatibility requirements:**

- **Windows 10 version 1803 and earlier:** The partition containing the VHD(x) image must use NTFS.
- **Windows 10 version 1809 and later:** Both NTFS and exFAT are supported.

Recommended filesystem choices:

- Internal hard drives: NTFS.
- USB storage devices: exFAT.

### 4. Boot Windows from the VHD(x) Image

1. Connect the Ventoy USB drive to your computer.
2. Boot your computer from the Ventoy USB drive.
3. Select the desired Windows `.vhd` or `.vhdx` file from the Ventoy boot menu.
4. Ventoy will use the Windows VHD Boot Plugin to load the virtual disk and initiate Windows Boot Manager.
5. Windows should proceed with the normal boot process.

**Boot mode compatibility:**

- Legacy BIOS: Supports Windows VHD(x) booting.
- UEFI: Supports 64-bit Windows only. 32-bit Windows is NOT supported in UEFI mode.

### 5. Boot a Windows VHD(x) Stored on a Local Hard Drive

Ventoy can also boot Windows VHD(x) images stored on an internal or external local disk instead of copying them to the Ventoy USB drive.

There are two available methods.

**Method 1: Boot Image Files in Local Disk**

Refer to the official Ventoy documentation:

https://www.ventoy.net/en/doc_vlnk.html

**Method 2: Custom GRUB Boot Menu**

You can create a custom boot menu entry using Ventoy's Menu Extension Plugin.

Documentation:

https://www.ventoy.net/en/plugin_grubmenu.html

Add the following entry to your `ventoy_grub.cfg` file:

    menuentry "Boot My Windows VHD" {
        set my_vhd_path="/VhdDir/Win10.vhd"

        if search -n -s vdiskhd -f "$my_vhd_path"; then
            vhdboot_common_func "($vdiskhd)$my_vhd_path"
        else
            echo "$my_vhd_path not found"
        fi
    }

**Customize the VHD(x) path:**

Change `my_vhd_path` to the absolute path of your actual VHD(x) file, relative to the root of the partition containing it.

For example:

    set my_vhd_path="/VhdDir/Win10.vhd"

Or:

    set my_vhd_path="/images/Win10H2.vhdx"

You do NOT need to specify the physical disk or partition where the VHD(x) file is stored. The GRUB `search` command automatically searches available disks and partitions for the specified file.

**IMPORTANT: Invalid path formats**

The following path formats are INVALID:

    set my_vhd_path="(hd1,1)/VhdDir/Win10.vhd"

    set my_vhd_path="E:\VhdDir\Win10.vhd"

    set my_vhd_path="\VhdDir\Win10.vhd"

Always use a forward-slash path relative to the root of the partition.

### 6. Troubleshooting and Important Notes

- If the VHD(x) image fails to boot, try another `ventoy_vhdboot.img` version from the official releases repository.
- Verify that the Windows VHD(x) image boots correctly using the traditional Windows VHD boot method.
- Verify that the partition containing the VHD(x) image uses a supported filesystem.
- Make sure `ventoy_vhdboot.img` is located in the correct `ventoy` directory on the main Ventoy partition.
- Remember that UEFI booting requires a 64-bit Windows installation.
- Both fixed-size and dynamically expanding VHD(x) images are supported.

### Official References

- Ventoy Windows VHD Boot Plugin: https://github.com/ventoy/vhdiso/releases
- Boot Image Files in Local Disk: https://www.ventoy.net/en/doc_vlnk.html
- Ventoy Menu Extension Plugin: https://www.ventoy.net/en/plugin_grubmenu.html
- Additional VHD Boot Information: http://bbs.c3.wuyou.net/forum.php?mod=viewthread&tid=414354&mobile=no
- Video Tutorial: https://www.youtube.com/watch?v=DZZ0DSGrXSM
