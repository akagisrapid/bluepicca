import Foundation
import PhotosUI
import SwiftUI

struct IdentifiableImage: Identifiable {
  let id = UUID()
  let image: UIImage
}

/// 返信先・引用元として画面に出す投稿。通知からも投稿からも作れる
struct ComposerTarget {
  let uri: String?
  let cid: String?
  let did: String
  let displayName: String
  let handle: String
  let avatarUrl: URL?
  let text: String

  init(post: Post) {
    uri = post.uri
    cid = post.cid
    did = post.author?.did ?? ""
    displayName = post.author?.displayName ?? post.author?.handle ?? ""
    handle = post.author?.handle ?? ""
    avatarUrl = post.author?.avatarUrl
    text = post.record?.text ?? ""
  }

  init(notification: NotificationItem) {
    uri = notification.uri
    cid = notification.cid
    did = notification.author.did
    displayName = notification.author.displayName ?? notification.author.handle ?? ""
    handle = notification.author.handle ?? ""
    avatarUrl = notification.author.avatarUrl
    text = notification.record?.text ?? ""
  }
}

enum ComposerMode {
  case new(text: String = "")
  case reply(ComposerTarget)
  case quote(ComposerTarget)
}

/// 新規・返信・引用の投稿画面の状態と送信処理
class PostComposerViewModel: ObservableObject {
  let mode: ComposerMode

  @Published var text: String = ""
  @Published var isPostCompleted: Bool = false
  @Published var isPostFailed: Bool = false
  @Published var isTextValid: Bool = false
  @Published var errorMessage: String = ""
  @Published var selectedImages: [IdentifiableImage] = []
  @Published var selectedPhotoItems: [PhotosPickerItem] = []
  @Published var isUploading: Bool = false
  @Published var uploadProgress: Double = 0.0
  /// 送信ボタンを押してから完了するまで true。リンクカードの OGP 取得中も連打を防ぐ
  @Published var isPosting: Bool = false
  // 返信・引用の制限（新規投稿だけが使う）
  @Published var selectedThreadgateRules: Set<ThreadgateRule> = []
  @Published var replyDisabled: Bool = false
  @Published var quotingDisabled: Bool = false

  let maxTextCount: Int = 300
  let maxImageCount: Int = 4

  init(mode: ComposerMode) {
    self.mode = mode
    if case .new(let text) = mode { self.text = text }
    // 引用は本文が空でも投稿できる
    isTextValid = isQuote
  }

  var isQuote: Bool {
    if case .quote = mode { return true }
    return false
  }

  var target: ComposerTarget? {
    switch mode {
    case .new: nil
    case .reply(let target), .quote(let target): target
    }
  }

  var textCountString: String {
    "\(text.count) / \(maxTextCount)"
  }

  func canAddMoreImages() -> Bool {
    selectedImages.count < maxImageCount
  }

  /// 本文か画像があり（引用は空でもよい）、上限文字数以内なら投稿できる
  func checkTextCount() {
    DispatchQueue.main.async { [weak self] in
      guard let self else { return }
      let hasContent = self.isQuote || !self.selectedImages.isEmpty || !self.text.isEmpty
      self.isTextValid = hasContent && self.text.count <= self.maxTextCount
    }
  }

  func removeImage(at index: Int) {
    guard index < selectedImages.count else { return }
    selectedImages.remove(at: index)
    if index < selectedPhotoItems.count {
      selectedPhotoItems.remove(at: index)
    }
    checkTextCount()
  }

  /// 画像を追加する。大きい画像は投稿時に圧縮されることを予告する
  func loadImage(from item: PhotosPickerItem) {
    Task { [weak self] in
      guard let self else { return }
      do {
        let data = try await item.loadTransferable(type: Data.self)
        guard let imageData = data, let image = UIImage(data: imageData) else { return }
        let originalSize = imageData.count

        guard let compressedData = ImageCompressionHelper.compressImage(image) else {
          await MainActor.run {
            self.errorMessage = String(localized: "この画像は使用できません")
          }
          return
        }
        let compressedSizeString = ImageCompressionHelper.formatFileSize(compressedData.count)
        let originalSizeString = ImageCompressionHelper.formatFileSize(originalSize)

        await MainActor.run {
          if self.appendImageIfPossible(image) {
            self.checkTextCount()
            if originalSize > ImageCompressionHelper.maxFileSizeBytes {
              self.errorMessage = String(
                localized: "画像が大きいため、投稿時に圧縮されます (\(originalSizeString) → \(compressedSizeString))"
              )
            }
          }
        }
      } catch {
        dlog("画像の読み込みエラー: \(error.localizedDescription)")
      }
    }
  }

  /// 上限内であれば画像を追加して `true` を返す。上限超過時は `errorMessage` を設定し `false`。
  @MainActor
  func appendImageIfPossible(_ image: UIImage) -> Bool {
    guard selectedImages.count < maxImageCount else {
      errorMessage = String(localized: "最大\(maxImageCount)枚まで選択できます")
      return false
    }
    selectedImages.append(IdentifiableImage(image: image))
    objectWillChange.send()
    return true
  }

  func post() async throws {
    do {
      // 返信先・引用元の URI / CID は画像を上げる前に確かめる
      var ref: (uri: String, cid: String)?
      if let target {
        guard let uri = target.uri, let cid = target.cid else {
          let message =
            isQuote
            ? String(localized: "引用に必要な情報が不足しています")
            : String(localized: "リプライに必要な情報が不足しています")
          throw NSError(
            domain: "PostComposer", code: -1, userInfo: [NSLocalizedDescriptionKey: message])
        }
        ref = (uri, cid)
      }

      let images = try await uploadSelectedImagesIfNeeded()
      let service = PostCreationService.shared
      switch (mode, ref) {
      case (.reply, let ref?):
        try await service.createReply(
          text: text, images: images, parentUri: ref.uri, parentCid: ref.cid)
      case (.quote, let ref?):
        try await service.createQuotePost(
          text: text, images: images, quotedUri: ref.uri, quotedCid: ref.cid)
      default:
        try await service.createPost(
          text: text,
          images: images,
          threadgateRules: selectedThreadgateRules,
          replyDisabled: replyDisabled,
          quotingDisabled: quotingDisabled)
      }

      await MainActor.run {
        isPostCompleted = true
        text = ""
        selectedImages = []
        selectedPhotoItems = []
        NotificationCenter.default.post(name: .postCreated, object: nil)
      }
    } catch {
      await MainActor.run {
        isUploading = false
        errorMessage = error.localizedDescription
        if (error as? HTTPError)?.statusCode == 429 {
          errorMessage = String(localized: "投稿回数制限に達しました。しばらく待ってから再度お試しください。")
          SessionManager.shared.clearSession()
        }
        isPostFailed = true
      }
      throw error
    }
  }

  /// 選択済み画像があればアップロードし、結果（空なら nil）を返す。
  private func uploadSelectedImagesIfNeeded() async throws -> [UploadedImage]? {
    guard !selectedImages.isEmpty else { return nil }
    await MainActor.run {
      isUploading = true
      uploadProgress = 0.0
    }
    let imagesToUpload = selectedImages.map { ImageToUpload(image: $0.image, alt: "画像の説明") }
    let uploaded = try await PostCreationService.shared.uploadImages(imagesToUpload) {
      [weak self] progress in
      Task { @MainActor in self?.uploadProgress = progress }
    }
    await MainActor.run {
      isUploading = false
      uploadProgress = 1.0
    }
    return uploaded.isEmpty ? nil : uploaded
  }
}
