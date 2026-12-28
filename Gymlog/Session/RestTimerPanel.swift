import SwiftUI

struct RestTimerPanel: View {
    @Environment(\.locale) private var locale
    let timer: RestTimer
    let apply: (RestTimerAction) -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let state = timer.state(at: context.date)
            VStack(alignment: .leading, spacing: 6) {
                status(state)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 16) { controls(state) }
                    VStack(alignment: .leading, spacing: 4) { controls(state) }
                }
                .buttonStyle(.borderless)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.bar)
        }
    }

    @ViewBuilder
    private func status(_ state: RestTimer.State) -> some View {
        switch state {
        case .running(let seconds):
            countdown("Descanso en curso", seconds: seconds)
        case .paused(let seconds):
            countdown("Descanso en pausa", seconds: seconds)
        case .finished:
            Text("Descanso terminado")
                .font(.headline)
        }
    }

    private func countdown(_ name: String, seconds: Int) -> some View {
        let spokenTime = Duration.seconds(seconds)
            .formatted(.units(allowed: [.minutes, .seconds], width: .wide).locale(locale))
        return Text("\(name) · \(seconds / 60):\(seconds % 60, format: .number.precision(.integerLength(2)))")
            .font(.headline)
            .monospacedDigit()
            .accessibilityLabel(Text(name))
            .accessibilityValue(Text(spokenTime))
    }

    @ViewBuilder
    private func controls(_ state: RestTimer.State) -> some View {
        if state != .finished {
            let paused = if case .paused = state { true } else { false }
            Button(paused ? "Reanudar descanso" : "Pausar descanso") {
                apply(paused ? .resume : .pause)
            }
            Menu("Opciones de descanso") {
                Button("Añadir 15 segundos") { apply(.adjust(by: 15)) }
                Button("Quitar 15 segundos") { apply(.adjust(by: -15)) }
                Button("Descartar descanso", role: .destructive) { apply(.discard) }
            }
        } else {
            Button("Descartar descanso", role: .destructive) { apply(.discard) }
        }
    }
}
