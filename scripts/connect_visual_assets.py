from pathlib import Path
import shutil
root = Path(__file__).resolve().parents[1]
base = Path("submodules/TelegramUI/Components")
targets = ["Stars/StarsTransactionsScreen", "Wallet/WalletScreen", "PeerInfo/PeerInfoVisualMediaPaneNode"]
for target in targets:
    shutil.copyfile(root / "overlay/VisualAssetPanel.swift", base / target / "Sources/VisualAssetPanel.swift")

def patch(path, before, after):
    p = Path(path)
    s = p.read_text()
    assert s.count(before) == 1, str(p) + ": upstream hook changed"
    p.write_text(s.replace(before, after, 1))

patch(base / targets[0] / "Sources/StarsBalanceComponent.swift",
    "            return CGSize(width: availableSize.width, height: contentHeight)",
    """            if VisualAssetPanel.place(in: self, kind: "Stars", frame: CGRect(x: 16, y: contentHeight, width: max(0, availableSize.width - 32), height: 56)) {
                contentHeight += 64
            }
            return CGSize(width: availableSize.width, height: contentHeight)""")
patch(base / targets[1] / "Sources/WalletScreen.swift",
    "        super.viewDidAppear(animated)",
    """        super.viewDidAppear(animated)
        let visualHost = self.view!
        VisualAssetPanel.place(in: visualHost, kind: "Money", frame: CGRect(x: 16, y: max(0, visualHost.bounds.height - visualHost.safeAreaInsets.bottom - 80), width: max(0, visualHost.bounds.width - 32), height: 64))""")
p = base / targets[2] / "Sources/PeerInfoGiftsPaneNode.swift"
s = p.read_text()
signature = "    public func update(size: CGSize, topInset: CGFloat, sideInset: CGFloat, bottomInset: CGFloat, deviceMetrics: DeviceMetrics, visibleHeight: CGFloat, isScrollingLockedAtTop: Bool, expandProgress: CGFloat, navigationHeight: CGFloat, presentationData: PresentationData, synchronous: Bool, transition: ContainedViewLayoutTransition) {"
assert s.count(signature) == 1
s = s.replace(signature, signature + """
        if self.peerId == self.context.account.peerId {
            VisualAssetPanel.place(in: self.view, kind: "Gifts", frame: CGRect(x: 16, y: max(topInset, size.height - bottomInset - 200), width: max(0, size.width - 32), height: 180))
        }
""", 1)
p.write_text(s)
