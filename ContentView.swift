import AVKit
import PhotosUI
import SwiftUI

struct ContentView: View {
    @State private var selectedItem: PhotosPickerItem?
    @State private var videoURL: URL?
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var startPiPTrigger = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.06, green: 0.07, blue: 0.10)
                    .ignoresSafeArea()

                VStack(spacing: 18) {
                    if let videoURL {
                        PiPVideoPlayerView(
                            videoURL: videoURL,
                            startPiPTrigger: $startPiPTrigger
                        )
                        .frame(maxWidth: .infinity, maxHeight: 380)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(Color.white.opacity(0.12), lineWidth: 1)
                        )

                        Button {
                            startPiPTrigger.toggle()
                        } label: {
                            Label("تشغيل في نافذة عائمة (PiP)", systemImage: "pip.enter")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Color.purple)
                    } else {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Color.white.opacity(0.05))
                            .frame(maxWidth: .infinity, maxHeight: 340)
                            .overlay {
                                VStack(spacing: 12) {
                                    if isLoading {
                                        ProgressView()
                                            .tint(.white)
                                        Text("جاري تحضير الفيديو...")
                                            .foregroundStyle(.secondary)
                                    } else {
                                        Image(systemName: "play.rectangle.on.rectangle")
                                            .font(.system(size: 46))
                                            .foregroundStyle(.blue)
                                        Text("اختر أي فيديو من الاستوديو\nلتشغيله في نافذة عائمة أثناء تصفح التطبيقات")
                                            .multilineTextAlignment(.center)
                                            .foregroundStyle(.secondary)
                                            .font(.subheadline)
                                            .padding(.horizontal)
                                    }
                                }
                            }
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }

                    PhotosPicker(
                        selection: $selectedItem,
                        matching: .videos,
                        photoLibrary: .shared()
                    ) {
                        Label(
                            videoURL == nil ? "اختر فيديو من الاستوديو" : "تغيير الفيديو",
                            systemImage: "photo.on.rectangle"
                        )
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.blue)
                }
                .padding(20)
            }
            .navigationTitle("مشغل الفيديو العائم")
            .navigationBarTitleDisplayMode(.inline)
            .preferredColorScheme(.dark)
            .onChange(of: selectedItem) { newItem in
                guard let newItem else { return }
                loadSelectedVideo(from: newItem)
            }
        }
    }

    private func loadSelectedVideo(from item: PhotosPickerItem) {
        isLoading = true
        errorMessage = nil

        Task {
            do {
                if let movie = try await item.loadTransferable(type: VideoTransferable.self) {
                    await MainActor.run {
                        self.videoURL = movie.url
                        self.isLoading = false
                    }
                } else {
                    await MainActor.run {
                        self.errorMessage = "تعذر تحميل الفيديو المحدد."
                        self.isLoading = false
                    }
                }
            } catch {
                await MainActor.run {
                    self.errorMessage = "حدث خطأ: \(error.localizedDescription)"
                    self.isLoading = false
                }
            }
        }
    }
}

struct VideoTransferable: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.url)
        } importing: { received in
            let tempDir = FileManager.default.temporaryDirectory
            let fileName = "picked_video_\(UUID().uuidString).\(received.file.pathExtension)"
            let destination = tempDir.appendingPathComponent(fileName)
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.copyItem(at: received.file, to: destination)
            return Self(url: destination)
        }
    }
}
