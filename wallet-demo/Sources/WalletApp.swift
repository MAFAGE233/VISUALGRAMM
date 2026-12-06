import SwiftUI

private let bg = Color(red: 0.063, green: 0.082, blue: 0.122)
private let panel = Color(red: 0.114, green: 0.165, blue: 0.208)
struct Quote: Decodable {
    let usd: Double
    let usd_24h_change: Double?
    let last_updated_at: Double?
}
@MainActor final class Market: ObservableObject {
    @Published var quotes: [String: Quote] = [:]
    @Published var status = "Загрузка котировок…"
    @Published var loading = false
    func refresh() async {
        guard !loading else { return }
        loading = true
        defer { loading = false }
        do {
            let url = URL(string: "https://api.coingecko.com/api/v3/simple/price?ids=ethereum,bitcoin,binancecoin,solana&vs_currencies=usd&include_24hr_change=true&include_last_updated_at=true")!
            var request = URLRequest(url: url)
            request.timeoutInterval = 20
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                status = "Курс недоступен. Потяните для повтора."
                return
            }
            quotes = try JSONDecoder().decode([String: Quote].self, from: data)
            status = "Котировки обновлены"
        } catch { status = "Нет связи. Последние данные могут устареть." }
    }
}
@main struct WalletApp: App {
    var body: some Scene { WindowGroup { WalletRoot().preferredColorScheme(.dark) } }
}
struct WalletRoot: View {
    @StateObject private var market = Market()
    @AppStorage("gramBalance") private var gramBalance = 84.0
    @State private var page = 0
    @State private var sheet: String?
    @State private var search = ""
    @State private var showWallets = false
    @State private var editingWalletName = ""
    @State private var renameWallet = false
    @AppStorage("walletName") private var walletName = "Мой кошелёк"
    @AppStorage("ethAmount") private var eth = "0.05"
    let assets = [("GRAM", "Gram", "", "diamond.fill", Color.cyan), ("ETH", "Ethereum", "ethereum", "diamond.fill", Color.indigo), ("BNB", "BNB", "binancecoin", "cube", Color.yellow), ("BTC", "Bitcoin", "bitcoin", "bitcoinsign", Color.orange), ("SOL", "Solana", "solana", "line.3.horizontal", Color.mint)]
    func money(_ value: Double) -> String { value.formatted(.currency(code: "USD")) }
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    if page == 0 { wallet }
                    else if page == 1 {
                        Text("Рынок").font(.largeTitle.bold())
                        TextField("Поиск по тикеру или названию", text: $search).padding(18).background(panel, in: RoundedRectangle(cornerRadius: 20))
                        assetList
                    } else { settings }
                }.padding(16)
            }.refreshable { await market.refresh() }
            HStack {
                tab("Кошелёк", "wallet.pass.fill", 0)
                tab("Рынок", "chart.line.uptrend.xyaxis", 1)
                tab("Настройки", "gearshape", 2)
            }.padding(.top, 12).padding(.bottom, 8).background(bg)
        }.background(bg).tint(.blue)
        .task { await market.refresh() }
        .sheet(isPresented: $showWallets) {
            NavigationStack {
                List {
                    Section {
                        HStack {
                            Image(systemName: "wallet.pass.fill").foregroundStyle(.orange)
                            VStack(alignment: .leading) {
                                Text(walletName).font(.headline)
                                Text("$245.00 · Demo").foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "checkmark").foregroundStyle(.blue)
                        }.padding(.vertical, 10)
                        Button("Переименовать кошелёк") {
                            editingWalletName = walletName
                            renameWallet = true
                        }
                    } footer: {
                        Text("Локальный демонстрационный портфель. Приватные ключи и реальные средства не хранятся.")
                    }
                }.scrollContentBackground(.hidden).background(bg)
                    .navigationTitle("Кошельки")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Готово") { showWallets = false }
                        }
                    }
                    .alert("Название кошелька", isPresented: $renameWallet) {
                        TextField("Название", text: $editingWalletName)
                        Button("Сохранить") {
                            let name = String(editingWalletName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(32))
                            if !name.isEmpty { walletName = name }
                        }
                        Button("Отмена", role: .cancel) {}
                    }
            }.preferredColorScheme(.dark)
        }
        .sheet(isPresented: Binding(get: { sheet != nil }, set: { if !$0 { sheet = nil } })) {
            NavigationStack {
                if ["Отправить", "Пополнить", "Обменять", "Стейкинг"].contains(sheet ?? "") {
                    DemoOperation(kind: sheet ?? "")
                        .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Закрыть") { sheet = nil } } }
                } else if sheet == "История" {
                    DemoHistory().toolbar { ToolbarItem(placement: .confirmationAction) { Button("Готово") { sheet = nil } } }
                } else {
                VStack(spacing: 24) {
                    Image(systemName: "info.circle.fill").font(.system(size: 48)).foregroundStyle(.blue)
                    Text("Демонстрационный кошелёк").font(.title2.bold())
                    Text("Операции с реальными средствами не выполняются. Баланс $245 и количество активов — локальные демонстрационные данные.").multilineTextAlignment(.center)
                    if sheet == "История" { Text("Демонстрационных операций пока нет").foregroundStyle(.secondary) }
                }.padding(24).navigationTitle(sheet ?? "").toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button("Готово") { sheet = nil } }
                }
                }
            }.preferredColorScheme(.dark)
        }
    }
    var wallet: some View {
        VStack(spacing: 28) {
            HStack {
                Button { sheet = "Demo QR" } label: { Image(systemName: "qrcode.viewfinder").font(.title2).frame(width: 44, height: 44) }
                Spacer()
                Button { showWallets = true } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "dollarsign.circle.fill")
                        Text(walletName).lineLimit(1).minimumScaleFactor(0.7)
                        Image(systemName: "chevron.down").font(.caption.bold())
                    }.font(.subheadline.bold()).padding(.horizontal, 14).frame(height: 44)
                        .background(Color.orange.opacity(0.85), in: Capsule())
                }.foregroundStyle(.white).accessibilityLabel("Выбрать кошелёк")
                Spacer()
                Button { sheet = "История" } label: { Image(systemName: "clock").font(.title2).frame(width: 40, height: 44) }
                Button { page = 2 } label: { Image(systemName: "gearshape").font(.title2).frame(width: 40, height: 44) }
            }
            VStack(spacing: 8) {
                Text("$245.00").font(.system(size: 52, weight: .semibold)).minimumScaleFactor(0.6)
                Text("DEMO · Локальный портфель").font(.caption.bold()).foregroundStyle(.blue)
            }.padding(.vertical, 12)
            HStack(alignment: .top) {
                action("Отправить", "arrow.up")
                action("Пополнить", "arrow.down")
                action("Обменять", "arrow.up.arrow.down")
                action("Стейкинг", "chart.bar")
            }
            Text("Ваш демонстрационный портфель").font(.headline).frame(maxWidth: .infinity, alignment: .leading).padding(22).background(panel, in: RoundedRectangle(cornerRadius: 24))
            HStack { Text("Крипто").font(.title2.bold()); Spacer(); Text("Demo").foregroundStyle(.blue) }
            assetList
        }
    }
    var assetList: some View {
        VStack(spacing: 0) {
            ForEach(assets.filter { search.isEmpty || $0.0.localizedCaseInsensitiveContains(search) || $0.1.localizedCaseInsensitiveContains(search) }, id: \.0) { asset in
                Button { sheet = asset.1 } label: {
                    HStack(spacing: 14) {
                        Image(systemName: asset.3).font(.title2).frame(width: 46, height: 46).background(asset.4, in: Circle()).foregroundStyle(.white)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(asset.0).font(.headline)
                            if let quote = market.quotes[asset.2] {
                                Text(money(quote.usd)).font(.subheadline).foregroundStyle(.secondary)
                                if let timestamp = quote.last_updated_at {
                                    Text(Date(timeIntervalSince1970: timestamp), style: .time).font(.caption2).foregroundStyle(.secondary)
                                }
                            } else { Text(asset.0 == "GRAM" ? "Курс: токен не определён" : "Курс недоступен").font(.caption).foregroundStyle(.secondary) }
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 6) {
                            Text(asset.0 == "GRAM" ? gramBalance.formatted() : asset.0 == "ETH" ? eth : "0").font(.headline)
                            Text("Demo").font(.caption).foregroundStyle(.secondary)
                        }
                    }.padding(16).contentShape(Rectangle())
                }.buttonStyle(.plain)
                if asset.0 != assets.last?.0 { Divider().padding(.leading, 76) }
            }
        }.background(panel, in: RoundedRectangle(cornerRadius: 24))
    }
    var settings: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Настройки").font(.largeTitle.bold())
            VStack(spacing: 20) {
                TextField("Название кошелька", text: $walletName)
                Divider()
                HStack { Text("ETH · Demo"); TextField("Количество", text: $eth).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
                Divider()
                Text("Deep Blue · Русский · USD")
            }.padding(22).background(panel, in: RoundedRectangle(cornerRadius: 24))
            Text(market.status).foregroundStyle(.secondary)
            Button("Обновить котировки") { Task { await market.refresh() } }.disabled(market.loading)
            Link("Data provided by CoinGecko", destination: URL(string: "https://www.coingecko.com/en/api")!)
            Text("Фиксированный итог $245 не пересчитывается по курсам. GRAM ожидает идентификации токена.").font(.footnote).foregroundStyle(.secondary)
        }
    }
    func tab(_ title: String, _ symbol: String, _ index: Int) -> some View {
        Button { page = index } label: {
            VStack(spacing: 7) { Image(systemName: symbol).font(.title2); Text(title).font(.caption) }.frame(maxWidth: .infinity)
        }.foregroundStyle(page == index ? .blue : .gray)
    }
    func action(_ title: String, _ symbol: String) -> some View {
        Button { sheet = title } label: {
            VStack(spacing: 9) {
                Image(systemName: symbol).font(.title2).frame(width: 52, height: 52).background(panel, in: Circle())
                Text(title).font(.caption)
            }.frame(maxWidth: .infinity)
        }.foregroundStyle(.white)
    }
}
