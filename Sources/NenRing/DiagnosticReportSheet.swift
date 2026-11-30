import AppKit
import SwiftUI

/// Walks a contributor through sharing a diagnostic report: what is inside,
/// saving it, and opening a GitHub issue to attach it to. The app never
/// uploads the file itself.
struct DiagnosticReportSheet: View {
    @ObservedObject var model: DashboardModel
    @Environment(\.dismiss) private var dismiss
    @State private var report: DiagnosticReport?
    @State private var prepared: PreparedDiagnosticReport?
    @State private var savedURL: URL?
    @State private var errorMessage: String?

    @State private var lastDirectReadFailed = false
    @State private var detailed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            localizedText("動作報告と診断レポート")
                .font(.title3.weight(.semibold))
            Picker("", selection: $detailed) {
                localizedText("動作状況を報告").tag(false)
                localizedText("診断ファイルを共有").tag(true)
            }
            .pickerStyle(.segmented)
            .accessibilityLabel(UIString.text("報告形式"))

            if detailed {
                localizedText("SSDの使用量や取得値を詳しく報告できます。内容を確認し、保存したJSONをGitHubの報告フォームに添付してください。")
                    .fixedSize(horizontal: false, vertical: true)
                if let prepared {
                    localizedText("保存するJSONの全文")
                    ScrollView {
                        Text(verbatim: String(decoding: prepared.data, as: UTF8.self))
                            .font(.caption.monospaced())
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(height: 160)
                    if !prepared.maskedFields.isEmpty {
                        let fields = prepared.maskedFields.keys.sorted().map {
                            "\($0) × \(prepared.maskedFields[$0, default: 0])"
                        }.joined(separator: ", ")
                        Text(UIString.format("自動マスク：%@", fields))
                            .font(.caption)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Label(UIString.text("含まないもの：シリアル番号、デバイスパス、デバイスID"), systemImage: "lock")
                    Label(UIString.text("含むもの：SSDの使用量（稼働時間、書込量）。日付は日単位に丸めます"), systemImage: "info.circle")
                    Label(UIString.text("アプリから自動で送信することはありません"), systemImage: "hand.raised")
                }
                .font(.callout)
                .foregroundStyle(AppColor.textSecondary)

                VStack(alignment: .leading, spacing: 10) {
                    step(1, "ファイルを保存します") {
                        HStack {
                            Button(UIString.text("保存…")) { save() }
                                .disabled(prepared == nil)
                            if let savedURL {
                                Button(UIString.text("Finderで表示")) {
                                    NSWorkspace.shared.activateFileViewerSelecting([savedURL])
                                }
                            }
                        }
                    }
                    step(2, "GitHubでIssueを開き、保存したファイルを本文の欄へドラッグします") {
                        Button(UIString.text("GitHubでIssueを開く")) {
                            if let prepared { NSWorkspace.shared.open(prepared.issueURL) }
                        }
                        .disabled(savedURL == nil)
                    }
                }

                if let savedURL {
                    Label(UIString.format("保存しました：%@", savedURL.lastPathComponent), systemImage: "checkmark.circle.fill")
                        .font(.callout)
                        .foregroundStyle(AppColor.positive)
                }
                if let errorMessage {
                    Label(UIString.message(errorMessage), systemImage: "exclamationmark.triangle.fill")
                        .font(.callout)
                        .foregroundStyle(AppColor.red)
                        .fixedSize(horizontal: false, vertical: true)
                }

            } else if let report {
                let summary = DiagnosticReportSharing.CompatibilitySummary(report, lastDirectReadFailed: lastDirectReadFailed,
                    japanese: UIString.locale.language.languageCode?.identifier == "ja")
                localizedText("このMacで取得できた項目を報告します。下の内容がGitHubの下書きに入ります。ファイルの添付は不要です。")
                    .fixedSize(horizontal: false, vertical: true)
                Text(verbatim: summary.text)
                    .textSelection(.enabled)
                    .font(.body.monospaced())
                HStack {
                    Button(UIString.text("GitHubで下書きを開く")) {
                        NSWorkspace.shared.open(summary.issueURL)
                    }
                    .buttonStyle(.borderedProminent)
                    Button(UIString.text("要約をコピー")) {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(summary.text, forType: .string)
                    }

                }
                localizedText("下書きを開いた後に内容を編集できます。GitHubで送信すると公開されます。")
                    .font(.callout)
            }

            HStack {
                localizedText("GitHubへの投稿にはアカウントが必要です。投稿者名と投稿内容は公開されます。")
                    .font(.caption)
                    .foregroundStyle(AppColor.textMuted)
                Spacer()
                Button(UIString.text("閉じる")) { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
        }
        .padding(20)
        .frame(width: 520)
        .onAppear {
            let snapshot = model.makeDiagnosticReport()
            lastDirectReadFailed = model.selectedDeviceDirectReadFailed
            report = snapshot
            do {
                prepared = try model.prepareDiagnosticReport(snapshot)
            } catch {
                prepared = nil
                errorMessage = UIString.text("共有用JSONを生成できませんでした。")
            }
        }
    }

    private func step<Content: View>(_ number: Int, _ title: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(verbatim: "\(number).")
                .font(.callout.monospacedDigit().weight(.semibold))
            VStack(alignment: .leading, spacing: 6) {
                localizedText(title)
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
                content()
            }
        }
    }

    private func save() {
        guard let prepared else { return }
        do {
            if let url = try model.saveDiagnosticReport(prepared) {
                savedURL = url
                errorMessage = nil
            }
        } catch {
            errorMessage = "診断レポートを保存できませんでした: \(error.localizedDescription)"
        }
    }
}
