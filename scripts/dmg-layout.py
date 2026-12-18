"""Write Finder's icon view on the mounted, writable Breather volume."""
from pathlib import Path
import sys

from ds_store import DSStore
from mac_alias import Alias


def configure(root):
    background = Alias.for_file(str(root / ".background" / "sky.tiff"))
    # Keep the build machine's temporary mount path out of the image.
    background.volume.posix_path = "/Volumes/Breather"
    with DSStore.open(str(root / ".DS_Store"), "w+") as store:
        store["."]["vSrn"] = ("long", 1)
        store["."]["icvl"] = ("type", b"icnv")
        store["."]["bwsp"] = {
            "ShowStatusBar": False, "ShowToolbar": False,
            "PreviewPaneVisibility": False, "SidebarWidth": 0,
            "ShowTabView": False, "ShowPathbar": False,
            "ShowSidebar": False, "ContainerShowSidebar": False,
            # The 640 x 400 artwork starts below the Finder title bar.
            "WindowBounds": "{{180, 150}, {640, 432}}",
        }
        store["."]["icvp"] = {
            "viewOptionsVersion": 1, "arrangeBy": "none",
            "backgroundType": 2, "backgroundImageAlias": background.to_bytes(),
            # Finder needs the RGB defaults even with an image background.
            "backgroundColorRed": 1.0, "backgroundColorGreen": 1.0, "backgroundColorBlue": 1.0,
            "gridOffsetX": 0.0, "gridOffsetY": 0.0, "gridSpacing": 100.0,
            "iconSize": 104.0, "textSize": 14.0, "labelOnBottom": True,
            "showItemInfo": False, "showIconPreview": False,
            "scrollPositionX": 0.0, "scrollPositionY": 0.0,
        }
        store["Breather.app"]["Iloc"] = (160, 183)
        store["Applications"]["Iloc"] = (480, 183)


if __name__ == "__main__":
    configure(Path(sys.argv[1]))
