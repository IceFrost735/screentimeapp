import PhotosUI
import SwiftUI

/// Compose a beg: a picture, a number of minutes, and an excuse in your own words.
struct AskView: View {
    @Environment(RoomStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var pickerItem: PhotosPickerItem?
    @State private var pickedJPEG: Data?
    @State private var pickedImage: UIImage?
    @State private var useSample = false
    @State private var minutes = 10
    @State private var excuse = ""
    @State private var sending = false
    @State private var errorMessage: String?
    @State private var sentCount = 0
    @FocusState private var excuseFocused: Bool

    private let choices = [5, 10, 15, 20, 30]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.l) {
                    photoArea

                    VStack(alignment: .leading, spacing: Theme.Space.s) {
                        Text("How long")
                            .font(.headline)
                        minutesPicker
                    }

                    VStack(alignment: .leading, spacing: Theme.Space.s) {
                        Text("Your excuse")
                            .font(.headline)
                        TextField("Make it good.", text: $excuse, axis: .vertical)
                            .lineLimit(3...6)
                            .focused($excuseFocused)
                            .submitLabel(.done)
                            .padding(Theme.Space.m)
                            .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous))
                            .onChange(of: excuse) { _, new in
                                if new.count > RoomState.maxExcuseLength {
                                    excuse = String(new.prefix(RoomState.maxExcuseLength))
                                }
                                // Return key finishes editing instead of adding a line.
                                if new.hasSuffix("\n") {
                                    excuse = String(new.dropLast())
                                    excuseFocused = false
                                }
                            }
                        Text("\(excuse.count)/\(RoomState.maxExcuseLength)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .accessibilityLabel("\(RoomState.maxExcuseLength - excuse.count) characters left")
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(Theme.accent)
                    }
                }
                .padding(.horizontal, Theme.Space.edge)
                .padding(.vertical, Theme.Space.m)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.paper.ignoresSafeArea())
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Button(action: send) {
                    if sending { ProgressView().tint(.white) } else { Text("Send ask for \(minutes) min") }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!canSend)
                .padding(.horizontal, Theme.Space.edge)
                .padding(.top, Theme.Space.m)
                .padding(.bottom, Theme.Space.s)
                .background(.bar)
            }
            .navigationTitle("Ask for time")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { excuseFocused = false }
                }
            }
            .onChange(of: pickerItem) { _, item in load(item) }
        }
        .sensoryFeedback(.success, trigger: sentCount)
        .interactiveDismissDisabled(sending)
    }

    // MARK: - Pieces

    @ViewBuilder private var photoArea: some View {
        let image: UIImage? = useSample ? store.image(for: PhotoStore.sampleRobotID) : pickedImage
        VStack(spacing: Theme.Space.m) {
            ZStack {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    VStack(spacing: Theme.Space.s) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.largeTitle)
                        Text("A picture or meme is required.")
                            .font(.subheadline)
                    }
                    .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 280)
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.photo, style: .continuous))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(image == nil ? "No picture yet" : "Picture chosen")

            ViewThatFits(in: .horizontal) {
                HStack(spacing: Theme.Space.s) { photoButtons }
                VStack(spacing: Theme.Space.s) { photoButtons }
            }
        }
    }

    @ViewBuilder private var photoButtons: some View {
        PhotosPicker(selection: $pickerItem, matching: .images, photoLibrary: .shared()) {
            Label(pickedImage == nil ? "Choose photo" : "Change photo", systemImage: "photo")
        }
        .buttonStyle(SecondaryButtonStyle())
        Button {
            useSample = true
            pickedJPEG = nil
            pickedImage = nil
            pickerItem = nil
            if excuse.isEmpty { excuse = DemoScene.robotExcuse }
        } label: {
            Label("Use sample photo", systemImage: "wand.and.stars")
        }
        .buttonStyle(SecondaryButtonStyle())
    }

    private var minutesPicker: some View {
        HStack(spacing: Theme.Space.s) {
            ForEach(choices, id: \.self) { value in
                Button {
                    minutes = value
                } label: {
                    Text("\(value)")
                        .font(.headline)
                        .monospacedDigit()
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .foregroundStyle(minutes == value ? Color.white : Theme.ink)
                        .background(minutes == value ? Theme.accent : Theme.card,
                                    in: RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous))
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel("\(value) minutes")
                .accessibilityAddTraits(minutes == value ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: minutes)
    }

    // MARK: - Logic

    private var hasPhoto: Bool { useSample || pickedJPEG != nil }

    private var canSend: Bool {
        hasPhoto && minutes > 0 && !excuse.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !sending && store.canAct
    }

    private func load(_ item: PhotosPickerItem?) {
        guard let item else { return }
        Task {
            guard let data = try? await item.loadTransferable(type: Data.self) else {
                errorMessage = "Couldn't load that photo. Try another."
                return
            }
            let jpeg = await Task.detached { PhotoStore.preparedJPEG(from: data) }.value
            guard let jpeg, let image = UIImage(data: jpeg) else {
                errorMessage = "Couldn't read that photo. Try another."
                return
            }
            pickedJPEG = jpeg
            pickedImage = image
            useSample = false
            errorMessage = nil
        }
    }

    private func send() {
        excuseFocused = false
        sending = true
        errorMessage = nil
        Task {
            do {
                try await store.submitBeg(minutes: minutes, excuse: excuse,
                                          jpeg: useSample ? nil : pickedJPEG,
                                          assetPhotoID: useSample ? PhotoStore.sampleRobotID : nil)
                sentCount += 1
                AccessibilityNotification.Announcement("Ask sent.").post()
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                sending = false
            }
        }
    }
}
