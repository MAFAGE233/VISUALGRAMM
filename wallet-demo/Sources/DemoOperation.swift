import SwiftUI

struct DemoRecord: Codable, Identifiable {
    var id = UUID()
    var date = Date()
    let action: String
    let amount: Double
    let asset: String
    let recipient: String
}
struct DemoOperation: View {
    let kind: String
    @Environment(\.dismiss) private var dismiss
    @AppStorage("gramBalance") private var gram = 84.0
    @AppStorage("demoStaked") private var staked = 0.0
    @AppStorage("demoUSDT") private var usdt = 0.0
    @AppStorage("demoLedger") private var ledger = Data()
    @AppStorage("demoGramRate") private var rate = ""
    @State private var amount = ""
    @State private var recipient = ""
    @State private var confirm = false
    @State private var message = ""
    @State private var scanner = false
    var value: Double { Double(amount.replacingOccurrences(of: ",", with: ".")) ?? 0 }
    var valid: Bool {
        value.isFinite && value > 0 && value <= 1_000_000_000 &&
        (kind == "Пополнить" || value <= gram) &&
        (kind != "Отправить" || !recipient.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) &&
        (kind != "Обменять" || (Double(rate) ?? 0) > 0)
    }
    var body: some View {
        Form {
            Section {
                Label("Только локальная Demo-операция", systemImage: "info.circle")
                Text("Реальные активы не отправляются. Итог $245 — фиксированный демонстрационный показатель.").font(.caption).foregroundStyle(.secondary)
            }
            if kind == "Отправить" {
                Section("Получатель") {
                    TextField("Адрес или имя", text: $recipient).textInputAutocapitalization(.never).autocorrectionDisabled()
                    Button("Сканировать QR") { scanner = true }
                }
            }
            Section("Сумма GRAM · Demo") {
                TextField("0", text: $amount).keyboardType(.decimalPad)
                Text("Доступно: " + gram.formatted() + " GRAM")
                HStack {
                    ForEach([25, 50, 75, 100], id: \.self) { percent in
                        percentageButton(percent)
                        if percent != 100 { Spacer() }
                    }
                }
            }
            if kind == "Обменять" {
                Section("GRAM → USDT · Demo") {
                    TextField("Ручной курс GRAM в USD", text: $rate).keyboardType(.decimalPad)
                    Text("Ручной Demo-курс, не рыночная котировка").font(.caption).foregroundStyle(.secondary)
                    Text("Получите: " + (value * (Double(rate) ?? 0)).formatted() + " USDT")
                }
            }
            if kind == "Стейкинг" {
                Section {
                    Text("Застейкано: " + staked.formatted() + " GRAM · Demo")
                    Text("Доходность не начисляется и не гарантируется.")
                    Button("Вернуть все из Demo-стейкинга") {
                        guard staked > 0 else { return }
                        append(action: "Возврат из стейкинга", amount: staked)
                        gram += staked; staked = 0
                    }.disabled(staked == 0)
                }
            }
            Section {
                Button("Продолжить") { confirm = true }.disabled(!valid)
            }
        }.navigationTitle(kind)
        .confirmationDialog("Подтвердить Demo-операцию?", isPresented: $confirm, titleVisibility: .visible) {
            Button("Подтвердить") { execute() }
            Button("Отмена", role: .cancel) {}
        } message: { Text("\(value.formatted()) GRAM · реальные средства не затрагиваются") }
        .alert("Demo", isPresented: Binding(get: { !message.isEmpty }, set: { if !$0 { message = "" } })) {
            Button("OK") { message = "" }
        } message: { Text(message) }
        .sheet(isPresented: $scanner) { QRScanner { recipient = $0; scanner = false } }
    }
    private func percentageButton(_ percent: Int) -> some View {
        let title: String = percent == 100 ? "MAX" : String(percent) + "%"
        return Button(title) {
            let fraction: Double = Double(percent) / 100.0
            let selected: Double = gram * fraction
            amount = String(selected)
        }.buttonStyle(.borderless)
    }
    func append(action: String, amount: Double) {
        var records = (try? JSONDecoder().decode([DemoRecord].self, from: ledger)) ?? []
        records.insert(DemoRecord(action: action, amount: amount, asset: "GRAM", recipient: recipient), at: 0)
        ledger = (try? JSONEncoder().encode(Array(records.prefix(1000)))) ?? Data()
    }
    func execute() {
        guard valid else { message = "Проверьте сумму, баланс и получателя."; return }
        switch kind {
        case "Пополнить": gram += value
        case "Обменять": gram -= value; usdt += value * (Double(rate) ?? 0)
        case "Стейкинг": gram -= value; staked += value
        default: gram -= value
        }
        append(action: kind, amount: value)
        amount = ""
        message = "Demo-операция сохранена в истории."
    }
}
struct DemoHistory: View {
    @AppStorage("demoLedger") private var ledger = Data()
    var records: [DemoRecord] { (try? JSONDecoder().decode([DemoRecord].self, from: ledger)) ?? [] }
    var body: some View {
        List {
            if records.isEmpty { Text("Ваша Demo-активность будет показана здесь").foregroundStyle(.secondary) }
            ForEach(records) { record in
                VStack(alignment: .leading, spacing: 6) {
                    HStack { Text(record.action); Spacer(); Text(record.amount.formatted() + " " + record.asset) }
                    Text("Demo · " + record.date.formatted()).font(.caption).foregroundStyle(.secondary)
                    if !record.recipient.isEmpty { Text(record.recipient).font(.caption).lineLimit(1) }
                }.padding(.vertical, 8)
            }
        }.navigationTitle("История · Demo")
    }
}
