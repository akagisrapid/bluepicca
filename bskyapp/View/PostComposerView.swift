import PhotosUI
import SwiftUI

/// 新規・返信・引用の投稿画面
struct PostComposerView: View {
  @Binding var isPresented: Bool
  @StateObject private var viewModel: PostComposerViewModel
  @Environment(\.modelContext) private var modelContext
  @FocusState private var isTextEditorFocused: Bool
  @State private var isShowDrafts = false
  @State private var isDraftSaved = false
  @State private var showReplyAudiencePicker = false

  init(mode: ComposerMode, isPresented: Binding<Bool>) {
    _isPresented = isPresented
    _viewModel = StateObject(wrappedValue: PostComposerViewModel(mode: mode))
  }

  private var isNewPost: Bool {
    if case .new = viewModel.mode { return true }
    return false
  }

  private var title: LocalizedStringKey {
    switch viewModel.mode {
    case .new: "新しいポスト"
    case .reply: "リプライ"
    case .quote: "引用ポスト"
    }
  }

  private var completedMessage: LocalizedStringKey {
    switch viewModel.mode {
    case .new: "送信完了"
    case .reply: "リプライを送信しました"
    case .quote: "引用ポストを送信しました"
    }
  }

  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        if case .reply(let target) = viewModel.mode {
          replyTargetHeader(target)
          Divider()
        }
        textEditorArea
        selectedImagesRow
        uploadProgressRow
        if case .quote(let target) = viewModel.mode {
          quotedPostPreview(target)
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
        Spacer()
        bottomToolbar
      }
      .navigationTitle(title)
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        if isNewPost {
          ToolbarItem(placement: .navigationBarTrailing) {
            Button(action: { saveDraft() }) {
              SwiftUI.Label("下書きに保存", systemImage: "doc.badge.plus").labelStyle(.iconOnly)
            }
            .disabled(viewModel.text.isEmpty)
          }
        }
        ToolbarItem(placement: .navigationBarTrailing) {
          Button("閉じる", systemImage: "xmark") { isPresented = false }
        }
      }
      .sheet(isPresented: $isShowDrafts) {
        DraftsView { draft in
          viewModel.text = draft.text
          viewModel.checkTextCount()
        }
      }
      .sheet(isPresented: $showReplyAudiencePicker) {
        ReplyRulePickerSheet(
          selectedRules: $viewModel.selectedThreadgateRules,
          replyDisabled: $viewModel.replyDisabled,
          quotingDisabled: $viewModel.quotingDisabled
        )
      }
      .alert("下書きを保存しました", isPresented: $isDraftSaved) {
        Button("OK") {}
      }
      .alert(isPresented: $viewModel.isPostCompleted) {
        Alert(title: Text(completedMessage), message: nil)
      }
      .alert(isPresented: $viewModel.isPostFailed) {
        Alert(title: Text("送信エラー"), message: Text(viewModel.errorMessage))
      }
      .onChange(of: viewModel.selectedPhotoItems) { _, newItems in
        if let latestItem = newItems.last {
          viewModel.loadImage(from: latestItem)
        }
      }
    }
  }

  // MARK: - Subviews

  private func replyTargetHeader(_ target: ComposerTarget) -> some View {
    HStack(alignment: .top, spacing: 10) {
      ProfileImageView(
        viewModel: AsyncImageViewModel(
          url: target.avatarUrl,
          imageSize: .timeline,
          alt: target.displayName
        ),
        actor: target.did
      )
      .frame(width: 36, height: 36)

      VStack(alignment: .leading, spacing: 2) {
        Text(target.displayName)
          .font(.subheadline)
          .fontWeight(.medium)
        Text(target.text)
          .font(.body)
          .foregroundColor(.secondary)
          .lineLimit(3)
      }

      Spacer()
    }
    .padding(.horizontal)
    .padding(.vertical, 10)
  }

  private func quotedPostPreview(_ target: ComposerTarget) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack(spacing: 6) {
        AsyncImage(url: target.avatarUrl) { image in
          image.resizable()
        } placeholder: {
          Circle().fill(Color(.systemGray5))
        }
        .frame(width: 16, height: 16)
        .clipShape(Circle())

        Text(target.displayName)
          .font(.caption)
          .fontWeight(.semibold)
          .foregroundColor(.primary)
          .lineLimit(1)

        Text("@\(target.handle)")
          .font(.caption2)
          .foregroundColor(.secondary)
          .lineLimit(1)
      }

      if !target.text.isEmpty {
        Text(target.text)
          .font(.caption)
          .foregroundColor(.primary)
          .lineLimit(4)
      }
    }
    .padding(10)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(Color(.systemGray6))
    .clipShape(RoundedRectangle(cornerRadius: 8))
    .overlay(
      RoundedRectangle(cornerRadius: 8)
        .stroke(Color(.systemGray4), lineWidth: 0.5)
    )
  }

  private var textEditorArea: some View {
    TextEditor(text: $viewModel.text)
      .padding(8)
      .overlay(
        RoundedRectangle(cornerRadius: 8)
          .stroke(viewModel.isTextValid ? Color.gray.opacity(0.3) : Color.red, lineWidth: 1)
      )
      .focused($isTextEditorFocused)
      .onChange(of: viewModel.text) {
        viewModel.checkTextCount()
      }
      .overlay(alignment: .topTrailing) {
        Text(viewModel.textCountString)
          .font(.caption)
          .foregroundColor(viewModel.isTextValid ? .secondary : .red)
          .padding(8)
      }
      .padding(.horizontal)
      .padding(.top, 8)
  }

  @ViewBuilder
  private var selectedImagesRow: some View {
    if !viewModel.selectedImages.isEmpty {
      ScrollView(.horizontal, showsIndicators: false) {
        HStack(spacing: 10) {
          ForEach(Array(viewModel.selectedImages.enumerated()), id: \.element.id) { index, item in
            Image(uiImage: item.image)
              .resizable()
              .scaledToFill()
              .frame(width: 80, height: 80)
              .clipShape(RoundedRectangle(cornerRadius: 8))
              .overlay(alignment: .topTrailing) {
                Button(action: { viewModel.removeImage(at: index) }) {
                  Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.red)
                    .background(Circle().fill(Color.white))
                }
                .padding(4)
              }
          }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
      }
    }
  }

  @ViewBuilder
  private var uploadProgressRow: some View {
    if viewModel.isUploading {
      let percent = Int(viewModel.uploadProgress * 100)
      HStack {
        ProgressView().scaleEffect(0.8)
        Text("アップロード中... \(percent)%")
          .font(.caption)
          .foregroundColor(.blue)
        Spacer()
      }
      .padding(.horizontal)
      .padding(.vertical, 4)
    }
  }

  private var bottomToolbar: some View {
    HStack {
      PhotosPicker(
        selection: $viewModel.selectedPhotoItems, maxSelectionCount: 1, matching: .images
      ) {
        SwiftUI.Label("画像を追加", systemImage: "photo.badge.plus")
          .labelStyle(.iconOnly)
          .font(.title2)
          .foregroundColor(viewModel.canAddMoreImages() ? .blue : .gray)
      }
      .disabled(!viewModel.canAddMoreImages())

      if isNewPost {
        Button(action: { isShowDrafts = true }) {
          SwiftUI.Label("下書き一覧", systemImage: "tray.and.arrow.down")
            .labelStyle(.iconOnly)
            .font(.title2)
            .foregroundColor(.blue)
        }
        .padding(.leading, 16)

        replyRuleButton
      }

      Spacer()

      postButton
    }
    .padding(.horizontal)
    .padding(.vertical, 12)
    .padding(.bottom, 8)
  }

  private var replyRuleButton: some View {
    let isRestricted =
      viewModel.replyDisabled || !viewModel.selectedThreadgateRules.isEmpty
      || viewModel.quotingDisabled
    return Button(action: { showReplyAudiencePicker = true }) {
      HStack(spacing: 4) {
        Image(systemName: isRestricted ? "lock.fill" : "globe")
          .font(.subheadline)
        Text(LocalizedStringKey(isRestricted ? "制限中" : "全員"))
          .font(.caption)
      }
      .foregroundColor(isRestricted ? .blue : .secondary)
    }
    .padding(.leading, 12)
  }

  private var postButton: some View {
    let canPost = viewModel.isTextValid && !viewModel.isUploading && !viewModel.isPosting
    return Button(action: {
      guard !viewModel.isPosting else { return }
      viewModel.isPosting = true
      Task {
        defer { viewModel.isPosting = false }
        do {
          try await viewModel.post()
          await MainActor.run { withAnimation { isPresented = false } }
        } catch {
          dlog("投稿の送信エラー: \(error)")
        }
      }
    }) {
      SwiftUI.Label("投稿", systemImage: "paperplane.fill")
        .labelStyle(.iconOnly)
        .font(.title2)
        .foregroundColor(canPost ? .blue : .gray)
    }
    .disabled(!canPost)
  }

  private func saveDraft() {
    guard !viewModel.text.isEmpty else { return }
    modelContext.insert(PostDraft(text: viewModel.text))
    isDraftSaved = true
  }
}
// MARK: - リプライ・引用制限選択シート

private struct ReplyRulePickerSheet: View {
  @Binding var selectedRules: Set<ThreadgateRule>
  @Binding var replyDisabled: Bool
  @Binding var quotingDisabled: Bool
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    NavigationStack {
      List {
        // MARK: リプライ制限
        Section {
          Button(action: { replyDisabled.toggle() }) {
            HStack {
              Image(systemName: "nosign")
                .frame(width: 24)
                .foregroundColor(replyDisabled ? .red : .primary)
              Text("返信不可")
                .foregroundColor(.primary)
              Spacer()
              if replyDisabled {
                Image(systemName: "checkmark")
                  .foregroundColor(.red)
              }
            }
          }
          ForEach(ThreadgateRule.allCases, id: \.self) { rule in
            Button(action: {
              guard !replyDisabled else { return }
              toggle(rule)
            }) {
              HStack {
                Image(systemName: rule.icon)
                  .frame(width: 24)
                  .foregroundColor(replyDisabled ? .secondary : .primary)
                Text(rule.label)
                  .foregroundColor(replyDisabled ? .secondary : .primary)
                Spacer()
                if selectedRules.contains(rule) {
                  Image(systemName: "checkmark")
                    .foregroundColor(replyDisabled ? .secondary : .blue)
                }
              }
            }
            .disabled(replyDisabled)
          }
        } header: {
          Text("リプライ")
        } footer: {
          Group {
            if replyDisabled {
              Text("返信不可がオンの場合、誰もリプライできません")
            } else if selectedRules.isEmpty {
              Text("チェックなし：全員がリプライできます")
            } else {
              Text("チェックした条件のいずれかに当てはまるユーザーがリプライできます")
            }
          }
        }

        // MARK: 引用制限
        Section {
          Button(action: { quotingDisabled.toggle() }) {
            HStack {
              Image(systemName: "quote.opening")
                .frame(width: 24)
                .foregroundColor(.primary)
              Text("引用を禁止する")
                .foregroundColor(.primary)
              Spacer()
              if quotingDisabled {
                Image(systemName: "checkmark")
                  .foregroundColor(.blue)
              }
            }
          }
        } header: {
          Text("引用")
        } footer: {
          Text(LocalizedStringKey(quotingDisabled ? "他のユーザーはこの投稿を引用できません" : "全員がこの投稿を引用できます"))
        }
      }
      .navigationTitle("投稿の制限設定")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .navigationBarTrailing) {
          Button("完了") { dismiss() }
        }
      }
    }
  }

  private func toggle(_ rule: ThreadgateRule) {
    if selectedRules.contains(rule) {
      selectedRules.remove(rule)
    } else {
      selectedRules.insert(rule)
    }
  }
}
