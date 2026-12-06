import Foundation
import UIKit

private struct VisualPanelGift: Decodable {
    let type: String
    let model: String
    let background: String
    let symbol: String
    let number: String
}
private struct VisualPanelState: Decodable {
    let enabled: Bool
    let balances: [String: String]
    let gifts: [VisualPanelGift]
}
final class VisualAssetPanel: UIView, UITableViewDataSource {
    private static let panelTag = 19583721
    private let kind: String
    private let titleLabel = UILabel()
    private let table = UITableView(frame: .zero, style: .plain)
    private var gifts: [VisualPanelGift] = []
    private var observer: NSObjectProtocol?
    private var state: VisualPanelState?
    private init(kind: String) {
        self.kind = kind
        super.init(frame: .zero)
        backgroundColor = .secondarySystemBackground
        layer.cornerRadius = 14
        clipsToBounds = true
        titleLabel.font = .systemFont(ofSize: 15, weight: .semibold)
        titleLabel.numberOfLines = 0
        titleLabel.textColor = .label
        titleLabel.accessibilityTraits = .staticText
        addSubview(titleLabel)
        table.dataSource = self
        table.rowHeight = 62
        table.backgroundColor = .clear
        table.register(UITableViewCell.self, forCellReuseIdentifier: "gift")
        addSubview(table)
        observer = NotificationCenter.default.addObserver(forName: Notification.Name("VisualManager.changed"), object: nil, queue: .main) { [weak self] _ in
            self?.reload()
        }
        reload()
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    deinit { if let observer = observer { NotificationCenter.default.removeObserver(observer) } }
    private func reload() {
        let url = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Visuals/demo-v1.json")
        state = (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode(VisualPanelState.self, from: $0) }
        isHidden = state?.enabled != true
        gifts = state?.gifts ?? []
        if kind == "Stars" {
            titleLabel.text = "Demo Stars: " + (state?.balances["Stars"] ?? "0")
        } else if kind == "Money" {
            titleLabel.text = "Demo · GRAM " + (state?.balances["Gram"] ?? "0") + "   TON " + (state?.balances["TON"] ?? "0")
        } else {
            titleLabel.text = "Demo Gifts · " + String(gifts.count)
        }
        table.isHidden = kind != "Gifts"
        table.reloadData()
        setNeedsLayout()
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        titleLabel.frame = CGRect(x: 12, y: 8, width: max(0, bounds.width - 24), height: kind == "Gifts" ? 30 : max(36, bounds.height - 16))
        table.frame = CGRect(x: 0, y: 40, width: bounds.width, height: max(0, bounds.height - 40))
    }
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { gifts.count }
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "gift", for: indexPath)
        let gift = gifts[indexPath.row]
        var config = cell.defaultContentConfiguration()
        config.text = "Demo · " + gift.type + " #" + gift.number
        config.secondaryText = gift.model + " · " + gift.background + " · " + gift.symbol
        config.image = UIImage(systemName: "gift.fill")
        cell.contentConfiguration = config
        cell.backgroundColor = .clear
        cell.selectionStyle = .none
        return cell
    }
    @discardableResult static func place(in host: UIView, kind: String, frame: CGRect) -> Bool {
        let panel: VisualAssetPanel
        if let current = host.viewWithTag(panelTag) as? VisualAssetPanel {
            panel = current
            panel.reload()
        } else {
            panel = VisualAssetPanel(kind: kind)
            panel.tag = panelTag
            host.addSubview(panel)
        }
        panel.frame = frame
        host.bringSubviewToFront(panel)
        return !panel.isHidden
    }
}
