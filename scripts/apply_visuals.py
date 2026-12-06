from pathlib import Path
import shutil
root = Path(__file__).resolve().parents[1]
shutil.copyfile(root / "overlay/VisualManager.swift", "submodules/SettingsUI/Sources/VisualManager.swift")
p = Path("submodules/TelegramUI/Components/PeerInfo/ProfileScreen/Sources/Settings/SettingsActions.swift")
s = p.read_text()
a = "    case privacyAndSecurity\n"
b = "        case .privacyAndSecurity:\n"
assert s.count(a) == 1 and s.count(b) == 1, "Upstream settings actions changed"
s = s.replace(a, a + "    case visuals\n", 1).replace(b, "        case .visuals:\n            self.trimPush(visualsController(context: context))\n" + b, 1)
p.write_text(s)
p = Path("submodules/TelegramUI/Components/PeerInfo/ProfileScreen/Sources/Settings/SettingsRowViews.swift")
s = p.read_text()
a = "                case .privacy:\n"
assert s.count(a) == 1, "Upstream settings rows changed"
s = s.replace(a, a + '                    cardRows.append(disclosure("visuals", icon: PresentationResourcesSettings.appearance, title: "Visuals · Demo", destination: .visuals))\n', 1)
p.write_text(s)

# Standard Settings entry point (Profile v1 remains the default upstream).
p = Path("submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoScreen.swift")
s = p.read_text()
a = "    case privacyAndSecurity\n"
assert s.count(a) == 1
p.write_text(s.replace(a, a + "    case visuals\n", 1))
p = Path("submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoScreenSettingsActions.swift")
s = p.read_text()
a = "        case .privacyAndSecurity:\n"
assert s.count(a) == 1
p.write_text(s.replace(a, "        case .visuals:\n            push(visualsController(context: self.context))\n" + a, 1))
p = Path("submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoSettingsItems.swift")
s = p.read_text()
a = "    let notificationsWarning: Bool"
assert s.count(a) == 1
s = s.replace(a, '    items[.advanced]!.append(PeerInfoScreenDisclosureItem(id: 900, text: "Visuals · Demo", icon: PresentationResourcesSettings.appearance, action: { interaction.openSettings(.visuals) }))\n\n' + a, 1)
p.write_text(s)
