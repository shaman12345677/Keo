import PhotosUI
import SwiftUI
import UIKit

/// Foťák přes UIImagePicker; album přes PHPicker (bez plného Photo Library entitlement textu).
struct CameraPicker: View {
    @Binding var imageData: Data?
    @Environment(\.dismiss) private var dismiss
    @State private var cameraAvailable = UIImagePickerController.isSourceTypeAvailable(.camera)

    var body: some View {
        Group {
            if cameraAvailable {
                CameraUIKitPicker(imageData: $imageData, dismiss: dismiss)
            } else {
                PhotoLibraryPicker(imageData: $imageData, dismiss: dismiss)
            }
        }
    }
}

private struct CameraUIKitPicker: UIViewControllerRepresentable {
    @Binding var imageData: Data?
    var dismiss: DismissAction

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        picker.allowsEditing = false
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraUIKitPicker

        init(_ parent: CameraUIKitPicker) {
            self.parent = parent
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let image = info[.originalImage] as? UIImage {
                parent.imageData = uprightJPEG(image)
            }
            parent.dismiss()
        }

        /// Vykreslí UIImage včetně imageOrientation, aby pixely nebyly vzhůru nohama.
        private func uprightJPEG(_ image: UIImage) -> Data? {
            let format = UIGraphicsImageRendererFormat.default()
            format.scale = 1
            format.opaque = true
            let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
            let upright = renderer.image { _ in
                image.draw(in: CGRect(origin: .zero, size: image.size))
            }
            return upright.jpegData(compressionQuality: 0.92)
        }
    }
}

private struct PhotoLibraryPicker: UIViewControllerRepresentable {
    @Binding var imageData: Data?
    var dismiss: DismissAction

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration(photoLibrary: .shared())
        config.filter = .images
        config.selectionLimit = 1
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: PhotoLibraryPicker

        init(_ parent: PhotoLibraryPicker) {
            self.parent = parent
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            guard let provider = results.first?.itemProvider,
                  provider.canLoadObject(ofClass: UIImage.self) else {
                parent.dismiss()
                return
            }
            provider.loadObject(ofClass: UIImage.self) { object, _ in
                DispatchQueue.main.async {
                    if let image = object as? UIImage {
                        self.parent.imageData = self.uprightJPEG(image)
                    }
                    self.parent.dismiss()
                }
            }
        }

        private func uprightJPEG(_ image: UIImage) -> Data? {
            let format = UIGraphicsImageRendererFormat.default()
            format.scale = 1
            format.opaque = true
            let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
            let upright = renderer.image { _ in
                image.draw(in: CGRect(origin: .zero, size: image.size))
            }
            return upright.jpegData(compressionQuality: 0.92)
        }
    }
}
