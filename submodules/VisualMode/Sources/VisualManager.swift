import Foundation
import UIKit
import Display
import LegacyUI
import AccountContext

public struct DemoGift: Codable {
    public var type: String
    public var model: String
    public var background: String
    public var symbol: String
    public var number: String
    
    public init(type: String, model: String, background: String, symbol: String, number: String) {
        self.type = type
        self.model = model
        self.background = background
        self.symbol = symbol
        self.number = number
    }
}

public struct DemoTransaction: Codable, Identifiable {
    public var id: String
    public var type: String // "gram_send", "gram_receive", "stars_send", "gift_send"
    public var amount: String
    public var peer: String
    public var timestamp: Int64
    
    public init(id: String, type: String, amount: String, peer: String, timestamp: Int64) {
        self.id = id
        self.type = type
        self.amount = amount
        self.peer = peer
        self.timestamp = timestamp
    }
}

public struct VisualState: Codable {
    public var enabled = false
    public var balances = ["Gram": "676782", "TON": "10020", "Stars": "100000"]
    public var gifts: [DemoGift] = []
    public var transactions: [DemoTransaction] = []
    
    public init() {}
}

/// Local demonstration data only. Never passed to TelegramCore or payment APIs.
public final class VisualManager {
    public static let shared = VisualManager()
    public static let changed = Notification.Name("VisualManager.changed")
    private let url: URL
    public private(set) var state: VisualState
    init() {
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Visuals", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        url = directory.appendingPathComponent("demo-v1.json")
        state = (try? JSONDecoder().decode(VisualState.self, from: Data(contentsOf: url))) ?? VisualState()
    }
    func update(_ body: (inout VisualState) -> Void) throws {
        var next = state
        body(&next)
        try JSONEncoder().encode(next).write(to: url, options: .atomic)
        state = next
        NotificationCenter.default.post(name: Self.changed, object: nil)
    }
    
    /// Add a fake Gram transfer transaction
    public func addFakeGramTransfer(amount: String, peer: String, isSend: Bool) {
        try? update { state in
            let transaction = DemoTransaction(
                id: UUID().uuidString,
                type: isSend ? "gram_send" : "gram_receive",
                amount: amount,
                peer: peer,
                timestamp: Int64(Date().timeIntervalSince1970)
            )
            state.transactions.insert(transaction, at: 0)
            
            // Update balance
            if isSend, let currentBalance = Double(state.balances["Gram"]?.replacingOccurrences(of: ",", with: ".") ?? "0"),
               let amountValue = Double(amount.replacingOccurrences(of: ",", with: ".")) {
                let newBalance = max(0, currentBalance - amountValue)
                state.balances["Gram"] = String(format: "%.2f", newBalance).replacingOccurrences(of: ".", with: ",")
            }
        }
    }
    
    /// Add a fake Stars gift transaction
    public func addFakeStarsGift(amount: String, peer: String) {
        try? update { state in
            let transaction = DemoTransaction(
                id: UUID().uuidString,
                type: "gift_send",
                amount: amount,
                peer: peer,
                timestamp: Int64(Date().timeIntervalSince1970)
            )
            state.transactions.insert(transaction, at: 0)
            
            // Update Stars balance
            if let currentBalance = Double(state.balances["Stars"] ?? "0"),
               let amountValue = Double(amount) {
                let newBalance = max(0, currentBalance - amountValue)
                state.balances["Stars"] = String(format: "%.0f", newBalance)
            }
        }
    }
    
    /// Check if visual mode intercepts real operations
    public var interceptsOperations: Bool {
        return state.enabled
    }
    
    /// Simulate successful operation completion
    public func simulateOperationSuccess(completion: @escaping () -> Void) {
        // Simulate network delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            completion()
        }
    }
}

private final class VisualsTableController: UITableViewController {
    private let manager = VisualManager.shared
    private var observer: NSObjectProtocol?
    init() { super.init(style: .insetGrouped) }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    deinit { if let observer = observer { NotificationCenter.default.removeObserver(observer) } }
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Visuals · Demo"
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(close))
        observer = NotificationCenter.default.addObserver(forName: VisualManager.changed, object: nil, queue: .main) { [weak self] _ in self?.tableView.reloadData() }
    }
    @objc private func close() { dismiss(animated: true) }
    private func save(_ body: (inout VisualState) -> Void) {
        do { try manager.update(body) } catch { message("Cannot save Demo settings: \(error.localizedDescription)") }
    }
    private func message(_ text: String) {
        let alert = UIAlertController(title: "Visuals · Demo", message: text, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    override func numberOfSections(in tableView: UITableView) -> Int { 4 }
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return [1, 3, 5 + (manager.state.enabled ? manager.state.gifts.count : 0), 1][section]
    }
    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? { ["General", "Demo Wallet", "NFT Collection · Demo", "Reset Settings"][section] }
    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        section == 1 ? "Local demonstration only. No purchases, transfers or withdrawals." : nil
    }
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "demo") ?? UITableViewCell(style: .subtitle, reuseIdentifier: "demo")
        cell.accessoryView = nil
        cell.detailTextLabel?.text = nil
        switch indexPath.section {
        case 0:
            cell.textLabel?.text = "Enable Visuals"
            let toggle = UISwitch()
            toggle.isOn = manager.state.enabled
            toggle.addTarget(self, action: #selector(toggleMode(_:)), for: .valueChanged)
            cell.accessoryView = toggle
        case 1:
            let currency = ["Gram", "TON", "Stars"][indexPath.row]
            cell.textLabel?.text = "\(currency) · Demo"
            cell.detailTextLabel?.text = manager.state.enabled ? manager.state.balances[currency] : "Visuals disabled"
        case 2:
            if indexPath.row < 5 { cell.textLabel?.text = ["Create Demo gift", "Generate 100", "Generate 500", "Generate 1000", "Delete collection"][indexPath.row] }
            else {
                let gift = manager.state.gifts[indexPath.row - 5]
                cell.textLabel?.text = "Demo · \(gift.type) #\(gift.number)"
                cell.detailTextLabel?.text = "\(gift.model) · \(gift.background) · \(gift.symbol)"
            }
        default: cell.textLabel?.text = "Reset all Demo settings"
        }
        return cell
    }
    @objc private func toggleMode(_ sender: UISwitch) { save { $0.enabled = sender.isOn } }
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if indexPath.section == 1 {
            let currency = ["Gram", "TON", "Stars"][indexPath.row]
            let alert = UIAlertController(title: "\(currency) · Demo", message: "Enter a nonnegative amount (up to 30 digits and 9 decimal places).", preferredStyle: .alert)
            alert.addTextField { $0.keyboardType = .decimalPad; $0.text = self.manager.state.balances[currency] }
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            alert.addAction(UIAlertAction(title: "Save", style: .default) { [weak self, weak alert] _ in
                let value = (alert?.textFields?.first?.text ?? "").replacingOccurrences(of: ",", with: ".").replacingOccurrences(of: " ", with: "")
                guard value.range(of: "^[0-9]{1,30}(\\.[0-9]{1,9})?$", options: .regularExpression) != nil else { self?.message("Invalid amount"); return }
                self?.save { $0.balances[currency] = value }
            })
            present(alert, animated: true)
        } else if indexPath.section == 2 {
            if indexPath.row == 0 { createGift(); return }
            save { state in
                if indexPath.row == 4 { state.gifts.removeAll() }
                else if indexPath.row < 4 {
                    let count = [0, 100, 500, 1000][indexPath.row]
                    state.gifts += (0..<count).map { _ in DemoGift(type: "Gift", model: ["Gold", "Silver", "Crystal"].randomElement()!, background: ["Blue", "Purple", "Green"].randomElement()!, symbol: ["Star", "Moon", "Sun"].randomElement()!, number: String(Int.random(in: 1...999999))) }
                } else { state.gifts.remove(at: indexPath.row - 5) }
            }
        } else if indexPath.section == 3 { save { $0 = VisualState() } }
    }
    private func createGift() {
        let alert = UIAlertController(title: "Create Demo gift", message: "Local collection metadata", preferredStyle: .alert)
        for label in ["Type", "Model", "Background / color", "Symbol", "Collectible number"] { alert.addTextField { $0.placeholder = label } }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Create", style: .default) { [weak self, weak alert] _ in
            guard let fields = alert?.textFields, fields.count == 5 else { return }
            let values = fields.map { String(($0.text ?? "").prefix(80)) }
            self?.save { $0.gifts.append(DemoGift(type: values[0], model: values[1], background: values[2], symbol: values[3], number: values[4])) }
        })
        present(alert, animated: true)
    }
}

public func visualsController(context: AccountContext) -> ViewController {
    let data = context.sharedContext.currentPresentationData.with { $0 }
    let controller = LegacyController(presentation: .modal(animateIn: true), theme: data.theme)
    controller.bind(controller: UINavigationController(rootViewController: VisualsTableController()))
    return controller
}
