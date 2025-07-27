import SwiftUI

struct TaskCardView: View {
    let task: TaskItem

    var body: some View {
        Text(task.title)
            .font(.title2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.2)))
    }
}

#Preview {
    TaskCardView(task: TaskItem(title: "Sample"))
        .padding()
        .frame(width: 280)
} 