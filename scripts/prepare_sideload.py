"""Main-app-only fallback for personal signing without an App Group entitlement.
Extensions cannot access this private container; never use it as shared storage.
"""
from pathlib import Path
p = Path("submodules/TelegramUI/Sources/AppDelegate.swift")
s = p.read_text()
old = "        let maybeAppGroupUrl = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupName)"
new = """        // Personal sideload signing may not grant the original App Group.
        // Keep the genuine shared container whenever it is available.
        var maybeAppGroupUrl = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupName)
        if maybeAppGroupUrl == nil {
            let privateContainer = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("VisualgramPrivate", isDirectory: true)
            do {
                try FileManager.default.createDirectory(at: privateContainer, withIntermediateDirectories: true)
                maybeAppGroupUrl = privateContainer
            } catch {
                let controller = UIViewController()
                controller.view.backgroundColor = .systemBackground
                let label = UILabel()
                label.text = "Visualgram could not open local storage.\\n" + error.localizedDescription
                label.numberOfLines = 0
                label.textAlignment = .center
                label.translatesAutoresizingMaskIntoConstraints = false
                controller.view.addSubview(label)
                NSLayoutConstraint.activate([
                    label.leadingAnchor.constraint(equalTo: controller.view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
                    label.trailingAnchor.constraint(equalTo: controller.view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
                    label.centerYAnchor.constraint(equalTo: controller.view.centerYAnchor)
                ])
                self.mainWindow?.presentNative(controller)
                return true
            }
        }"""
assert s.count(old) == 1, "Upstream startup container lookup changed"
p.write_text(s.replace(old, new, 1))
