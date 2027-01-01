import SwiftUI
import CallKit
import UIKit

struct ContentView: View {

    @State private var rules: [PrefixEngine.Rule] = []
    @State private var newPrefix: String = ""
    @State private var newTotalDigits: Int = 10
    @State private var alertMessage: String = ""
    @State private var showAlert: Bool = false
    @State private var isReloading: Bool = false
    @State private var extensionStatus: String = "Đang kiểm tra..."

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Thêm đầu số cần chặn")) {
                    TextField("Ví dụ: 028 hoặc 0281234", text: $newPrefix)
                        .keyboardType(.numberPad)

                    Picker("Số đầy đủ có", selection: $newTotalDigits) {
                        Text("10 chữ số (di động)").tag(10)
                        Text("11 chữ số (cố định 02x)").tag(11)
                    }

                    Button(action: addRule) {
                        Label("Thêm vào danh sách chặn", systemImage: "plus.circle.fill")
                    }
                }

                Section(header: Text("Danh sách đầu số (\(rules.count))")) {
                    if rules.isEmpty {
                        Text("Chưa có đầu số nào. Hãy thêm ở trên.")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(rules) { rule in
                            RuleRow(rule: rule,
                                    onToggle: { toggle(rule) })
                        }
                        .onDelete(perform: deleteRules)
                    }
                }

                Section(header: Text("Tổng số sẽ bị chặn")) {
                    HStack {
                        Text("Danh sách hiện tại")
                        Spacer()
                        Text(numberFormatter.string(from: NSNumber(value: PrefixEngine.totalCount(for: rules))) ?? "0")
                            .fontWeight(.semibold)
                    }
                }

                Section(header: Text("Kích hoạt chặn")) {
                    Text(extensionStatus)
                        .font(.footnote)
                        .foregroundColor(.secondary)

                    Button(action: reloadExtension) {
                        HStack {
                            Label("Tải lại danh sách chặn", systemImage: "arrow.clockwise")
                            if isReloading {
                                Spacer()
                                ProgressView()
                            }
                        }
                    }
                    .disabled(isReloading)

                    Button(action: openCallBlockingSettings) {
                        Label("Mở Cài đặt chặn cuộc gọi", systemImage: "gear")
                    }
                }

                Section(header: Text("Hướng dẫn")) {
                    Text("1. Thêm đầu số cần chặn ở trên.\n2. Bấm \"Tải lại danh sách chặn\".\n3. Vào Cài đặt > Điện thoại > Gọi bị chặn & nhận diện cuộc gọi, bật HoangAnhCALL.")
                        .font(.footnote)
                    Text("Lưu ý: iOS chỉ chặn theo số đầy đủ, không chặn theo đầu số. App sẽ sinh toàn bộ số từ đầu số bạn nhập, nên đầu số càng ngắn thì danh sách càng lớn và càng chậm.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("HoangAnhCALL")
            .alert(isPresented: $showAlert) {
                Alert(title: Text("HoangAnhCALL"), message: Text(alertMessage), dismissButton: .default(Text("Đã hiểu")))
            }
            .onAppear {
                rules = SharedStore.loadRules()
                refreshExtensionStatus()
            }
        }
    }

    private let numberFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = "."
        return f
    }()

    // MARK: - Hành động

    private func addRule() {
        do {
            let rule = try PrefixEngine.validate(prefix: newPrefix,
                                                 totalDigits: newTotalDigits,
                                                 existing: rules)
            if let index = rules.firstIndex(where: { $0.prefix == rule.prefix && $0.totalDigits == rule.totalDigits }) {
                rules[index].enabled = true
            } else {
                rules.append(rule)
            }
            SharedStore.saveRules(rules)
            newPrefix = ""
        } catch {
            alertMessage = error.localizedDescription
            showAlert = true
        }
    }

    private func toggle(_ rule: PrefixEngine.Rule) {
        guard let index = rules.firstIndex(where: { $0.id == rule.id }) else { return }
        rules[index].enabled.toggle()
        SharedStore.saveRules(rules)
    }

    private func deleteRules(at offsets: IndexSet) {
        rules.remove(atOffsets: offsets)
        SharedStore.saveRules(rules)
    }

    private func reloadExtension() {
        isReloading = true
        CXCallDirectoryManager.sharedInstance.reloadExtension(withIdentifier: SharedStore.extensionBundleID) { error in
            DispatchQueue.main.async {
                isReloading = false
                if let error = error {
                    alertMessage = "Chưa tải lại được danh sách: \(error.localizedDescription)\nHãy kiểm tra trong Cài đặt > Điện thoại > Gọi bị chặn & nhận diện cuộc gọi xem HoangAnhCALL đã được bật chưa."
                } else {
                    alertMessage = "Đã tải lại danh sách chặn xong."
                }
                showAlert = true
                refreshExtensionStatus()
            }
        }
    }

    private func refreshExtensionStatus() {
        CXCallDirectoryManager.sharedInstance.getEnabledStatusForExtension(withIdentifier: SharedStore.extensionBundleID) { status, error in
            DispatchQueue.main.async {
                if let error = error {
                    extensionStatus = "Không đọc được trạng thái: \(error.localizedDescription)"
                    return
                }
                switch status {
                case .enabled:
                    extensionStatus = "Trạng thái: đang bật trong Cài đặt."
                case .disabled:
                    extensionStatus = "Trạng thái: chưa bật. Vào Cài đặt > Điện thoại > Gọi bị chặn & nhận diện cuộc gọi để bật."
                case .unknown:
                    extensionStatus = "Trạng thái: chưa xác định."
                @unknown default:
                    extensionStatus = "Trạng thái: chưa xác định."
                }
            }
        }
    }

    private func openCallBlockingSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}

struct RuleRow: View {
    let rule: PrefixEngine.Rule
    let onToggle: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(rule.prefix)
                    .font(.headline)
                Text("Chặn \(formatted(PrefixEngine.count(for: rule))) số (\(rule.totalDigits) chữ số)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Toggle("", isOn: Binding(get: { rule.enabled }, set: { _ in onToggle() }))
                .labelsHidden()
        }
    }

    private func formatted(_ value: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = "."
        return f.string(from: NSNumber(value: value)) ?? "\(value)"
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
