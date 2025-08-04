import SwiftUI

struct TaskCardView: View {
    // MARK: - Layout Constants
    private struct LayoutConstants {
        static let cardSpacing: CGFloat = 8
        static let closeButtonLeadingPadding: CGFloat = 4
        static let textFieldVerticalPadding: CGFloat = 6
        static let cardHorizontalPadding: CGFloat = 8
        static let cardVerticalPadding: CGFloat = 8
        static let cardCornerRadius: CGFloat = 12
        static let shadowRadius: CGFloat = 4
        static let shadowRadiusInStack: CGFloat = 8
        static let shadowOffsetY: CGFloat = 2
        static let shadowOffsetYInStack: CGFloat = 4
        static let shadowOpacity: Double = 0.1
        static let shadowOpacityInStack: Double = 0.15
        static let strokeOpacity: Double = 0.2
        static let strokeLineWidth: CGFloat = 0.5
        static let titleFontSize: CGFloat = 15
    }
    
    // MARK: - Animation Constants
    private struct AnimationConstants {
        static let springResponse: CGFloat = 0.3
        static let springDamping: CGFloat = 0.7
    }
    
    @State private var isEditing = false
    @State private var draftTitle: String = ""
    @FocusState private var isTextFieldFocused: Bool
    
    let task: TaskItem
    var isInStack: Bool = false
    var onClose: (() -> Void)? = nil
    var onCommit: ((String) -> Void)? = nil

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: LayoutConstants.cardSpacing) {
                // Close button
                Button(action: { onClose?() }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .padding(.leading, LayoutConstants.closeButtonLeadingPadding)
                
                if isEditing {
                    TextField("Title", text: $draftTitle)
                        .textFieldStyle(.plain)
                        .padding(.vertical, LayoutConstants.textFieldVerticalPadding)
                        .focused($isTextFieldFocused)
                        .onSubmit {
                            commitEdit()
                        }
                        .onAppear {
                            isTextFieldFocused = true
                        }
                } else {
                    Text(task.title)
                        .font(.system(size: LayoutConstants.titleFontSize, weight: .medium))
                        .foregroundColor(.primary)
                        .onTapGesture {
                            startEditing()
                        }
                }
                Spacer()
            }
            .padding(.horizontal, LayoutConstants.cardHorizontalPadding)
            .padding(.vertical, LayoutConstants.cardVerticalPadding)
        }
        .background(
            RoundedRectangle(cornerRadius: LayoutConstants.cardCornerRadius)
                .fill(.ultraThinMaterial)
                .shadow(
                    color: .black.opacity(isInStack ? LayoutConstants.shadowOpacityInStack : LayoutConstants.shadowOpacity),
                    radius: isInStack ? LayoutConstants.shadowRadiusInStack : LayoutConstants.shadowRadius,
                    x: 0,
                    y: isInStack ? LayoutConstants.shadowOffsetYInStack : LayoutConstants.shadowOffsetY
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: LayoutConstants.cardCornerRadius)
                .stroke(.white.opacity(LayoutConstants.strokeOpacity), lineWidth: LayoutConstants.strokeLineWidth)
        )
        .onTapGesture {
            if !isEditing {
                startEditing()
            }
        }
    }
    
    private func startEditing() {
        draftTitle = task.title
        withAnimation(.spring(response: AnimationConstants.springResponse, dampingFraction: AnimationConstants.springDamping)) {
            isEditing = true
        }
    }
    
    private func commitEdit() {
        let trimmedTitle = draftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedTitle.isEmpty {
            onCommit?(trimmedTitle)
        }
        withAnimation(.spring(response: AnimationConstants.springResponse, dampingFraction: AnimationConstants.springDamping)) {
            isEditing = false
        }
    }
}

#Preview {
    let sample = TaskItem(title: "Sample")
    TaskCardView(task: sample, onClose: {}, onCommit: {_ in})
        .padding()
        .frame(width: 280)
} 