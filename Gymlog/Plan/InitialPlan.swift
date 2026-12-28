import Foundation

enum InitialPlan {
    static func make(activation: LocalDate) -> PlanVersion {
        let legPress = ExerciseVariant(name: "Prensa", loadConvention: .machine)
        let legExtension = ExerciseVariant(name: "Extensión de cuádriceps", loadConvention: .machine)
        let legCurl = ExerciseVariant(name: "Curl femoral", loadConvention: .machine)
        let inclinePress = ExerciseVariant(name: "Press inclinado con mancuernas", loadConvention: .perDumbbell)
        let chestPress = ExerciseVariant(name: "Press de pecho en máquina", loadConvention: .machine)
        let overheadPress = ExerciseVariant(name: "Press militar")
        let lateralRaise = ExerciseVariant(name: "Elevaciones laterales")
        let bayesianCurl = ExerciseVariant(name: "Curl Bayesian", loadConvention: .machine)
        let preacherCurl = ExerciseVariant(name: "Curl predicador")
        let ropeExtension = ExerciseVariant(name: "Extensión de tríceps con cuerda", loadConvention: .machine)
        let singleSideExtension = ExerciseVariant(
            name: "Extensión unilateral de tríceps", mode: .weightedPerSide
        )

        func arms() -> [ExerciseAppearance] {
            [
                accessory(bayesianCurl, 2, 10...15),
                accessory(preacherCurl, 2, 10...15),
                accessory(ropeExtension, 2, 10...15),
                accessory(singleSideExtension, 2, 10...15),
            ]
        }

        let monday = PlanDay(
            name: "Fuerza 1", weekday: .monday, duration: 80...95,
            appearances: [
                compound(legPress, 3, 8...12),
                accessory(legExtension, 2, 12...15),
                accessory(ExerciseVariant(name: "Aductores en máquina", loadConvention: .machine), 2, 12...15),
                compound(inclinePress, 2, 8...12),
                compound(chestPress, 2, 8...12),
                compound(ExerciseVariant(name: "Remo en polea", loadConvention: .machine), 3, 8...12),
                compound(ExerciseVariant(name: "Jalón neutro", loadConvention: .machine), 2, 10...12),
                compound(overheadPress, 3, 8...12),
                accessory(lateralRaise, 3, 12...20),
            ] + arms() + [
                abdominal(ExerciseVariant(name: "Crunch", mode: .bodyweight), 2, 12...15),
                abdominal(ExerciseVariant(name: "Plancha", mode: .timed), 2, 30...45),
            ]
        )
        let wednesday = PlanDay(
            name: "Fuerza 2", weekday: .wednesday, duration: 85...100,
            appearances: [
                compound(ExerciseVariant(name: "Peso muerto rumano"), 3, 8...10, initialRIR: 3...3),
                accessory(legCurl, 2, 10...15),
                compound(ExerciseVariant(name: "Prensa con pies altos", loadConvention: .machine), 2, 10...12),
                compound(chestPress, 4, 8...12),
                compound(ExerciseVariant(name: "Remo con agarre cerrado"), 3, 8...12),
                compound(ExerciseVariant(name: "Jalón", loadConvention: .machine), 2, 10...12),
                compound(overheadPress, 3, 8...12),
                accessory(lateralRaise, 3, 12...20),
            ] + arms() + [
                abdominal(ExerciseVariant(name: "Crunch en polea", loadConvention: .machine), 2, 12...15),
                abdominal(
                    ExerciseVariant(name: "Pallof", mode: .weightedPerSide, loadConvention: .machine), 2, 10...12
                ),
            ]
        )
        let friday = PlanDay(
            name: "Fuerza 3", weekday: .friday, duration: 85...100,
            appearances: [
                compound(ExerciseVariant(name: "Zancada búlgara", mode: .weightedPerSide), 2, 8...12, initialRIR: 3...3),
                accessory(legExtension, 2, 12...15),
                accessory(legCurl, 2, 10...15),
                compound(chestPress, 3, 8...12),
                compound(inclinePress, 2, 8...12),
                compound(ExerciseVariant(name: "Remo en T"), 3, 8...12),
                compound(ExerciseVariant(name: "Remo en máquina", loadConvention: .machine), 2, 8...12),
                compound(overheadPress, 3, 8...12),
                accessory(lateralRaise, 2, 12...20),
            ] + arms() + [
                abdominal(ExerciseVariant(name: "Dead bug", mode: .bodyweightPerSide), 2, 8...12),
                accessory(ExerciseVariant(name: "Gemelos"), 2, 12...20),
            ]
        )
        return PlanVersion(activation: activation, days: [monday, wednesday, friday])
    }

    private static func compound(
        _ variant: ExerciseVariant, _ sets: Int, _ target: ClosedRange<Int>, initialRIR: ClosedRange<Int>? = nil
    ) -> ExerciseAppearance {
        ExerciseAppearance(variant: variant, sets: sets, target: target, rir: 2...2, restSeconds: 150, initialRIR: initialRIR)
    }

    private static func accessory(
        _ variant: ExerciseVariant, _ sets: Int, _ target: ClosedRange<Int>
    ) -> ExerciseAppearance {
        ExerciseAppearance(variant: variant, sets: sets, target: target, rir: 1...2, restSeconds: 90)
    }

    private static func abdominal(
        _ variant: ExerciseVariant, _ sets: Int, _ target: ClosedRange<Int>
    ) -> ExerciseAppearance {
        ExerciseAppearance(variant: variant, sets: sets, target: target, restSeconds: 90)
    }
}
