import SwiftUI

// MARK: - Minimalist Start Page (Required First & Last Name + Language + Clean Flat CTA)

struct QuranStartView: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Namespace private var langNamespace

    @State private var firstNameDraft: String = ""
    @State private var lastNameDraft: String = ""
    @State private var appeared: Bool = false
    @State private var glowDrift: Bool = false
    @FocusState private var focusedField: NameField?

    private enum NameField: Hashable {
        case first
        case last
    }

    let onContinue: () -> Void

    private var canContinue: Bool {
        !firstNameDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !lastNameDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    var body: some View {
        let t = theme.tokens
        let isDark = isDarkResolved
        let lang = store.language

        ZStack {
            QuranLiquidCanvas()
                .animation(.easeInOut(duration: 0.40), value: store.selectedTheme)
                .animation(.easeInOut(duration: 0.35), value: store.appearanceMode)
                .onTapGesture { focusedField = nil }

            GeometryReader { proxy in
                let w = proxy.size.width
                let h = proxy.size.height
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                t.softGold.opacity(isDark ? 0.22 : 0.24),
                                t.accent.opacity(isDark ? 0.12 : 0.08),
                                .clear
                            ],
                            center: .center,
                            startRadius: 10,
                            endRadius: w * 0.65
                        )
                    )
                    .frame(width: w * 1.25, height: w * 1.25)
                    .offset(x: glowDrift ? w * 0.08 : -w * 0.08, y: h * 0.04)
                    .blur(radius: 40)
            }
            .allowsHitTesting(false)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // Top Row: Appearance quick toggle + EN / ID segmented pill
                    HStack {
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                store.appearanceMode = isDark ? .light : .dark
                            }
                        } label: {
                            Image(systemName: isDark ? "sun.max" : "moon")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                                .frame(width: 36, height: 36)
                                .quranGlassOrb()
                        }
                        .quranLiquidPress()

                        Spacer()

                        QuranSegmentedPillTrack {
                            ForEach(AppLanguage.allCases) { option in
                                let selected = store.language == option
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) { store.language = option }
                                } label: {
                                    Text(option.shortLabel)
                                        .font(.system(size: 12, weight: selected ? .semibold : .medium))
                                        .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                        .frame(width: 44, height: 28)
                                        .modifier(ActiveGlassPillModifier(isActive: selected, id: "startLangPill", namespace: langNamespace))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .frame(width: 100)
                    }
                    .padding(.top, 12)
                    .opacity(appeared ? 1 : 0)

                    Spacer(minLength: 42)

                    // Brand Mark + Copy
                    VStack(spacing: 16) {
                        QuranBrandMarkIcon(size: 62, pageColor: t.accent, starColor: t.softGold)
                            .scaleEffect(appeared ? 1.0 : 0.90)

                        VStack(spacing: 6) {
                            Text("Al-Qur'an")
                                .font(.system(size: 31, weight: .semibold))
                                .tracking(-0.7)
                                .foregroundStyle(t.primaryInk)

                            Text(L.startSubtitle(lang))
                                .font(.system(size: 14.5))
                                .foregroundStyle(t.secondaryInk)
                                .multilineTextAlignment(.center)
                        }
                    }
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 12)

                    Spacer(minLength: 34)

                    // Clean Minimalist Name Inputs (Required: First & Last Name)
                    VStack(spacing: 10) {
                        nameField(
                            text: $firstNameDraft,
                            placeholder: L.firstNamePlaceholder(lang),
                            field: .first,
                            submitLabel: .next
                        ) {
                            focusedField = .last
                        }

                        nameField(
                            text: $lastNameDraft,
                            placeholder: L.lastNamePlaceholder(lang),
                            field: .last,
                            submitLabel: .done
                        ) {
                            focusedField = nil
                        }

                        if !canContinue {
                            Text(L.nameRequiredHint(lang))
                                .font(.system(size: 11.5))
                                .foregroundStyle(t.secondaryInk.opacity(0.85))
                                .padding(.top, 2)
                        }
                    }
                    .frame(maxWidth: 320)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 14)

                    Spacer(minLength: 28)

                    // Atmosphere quick dots + clean flat Start Reading button + copyright
                    VStack(spacing: 20) {
                        VStack(spacing: 9) {
                            Text(L.chooseAtmosphere(lang))
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(t.secondaryInk)

                            HStack(spacing: 12) {
                                ForEach(QuranAppTheme.startPageQuickThemes) { option in
                                    let selected = store.selectedTheme == option
                                    let preview = option.previewTokens(isDark: isDark)
                                    Button {
                                        QuranHaptics.selection()
                                        withAnimation(QuranLiquidSpring.viscous) { store.selectedTheme = option }
                                    } label: {
                                        ZStack {
                                            Circle()
                                                .fill(preview.canvas)
                                                .frame(width: 34, height: 34)
                                                .overlay {
                                                    if let scenic = option.scenicKind,
                                                       let img = QuranScenicBackdropCache.previewThumb(for: scenic, isDark: isDark) {
                                                        Image(uiImage: img)
                                                            .resizable()
                                                            .scaledToFill()
                                                            .clipShape(Circle())
                                                    }
                                                }

                                            Circle()
                                                .strokeBorder(selected ? t.accent : t.strongHairline, lineWidth: selected ? 2.2 : 0.8)
                                                .frame(width: selected ? 42 : 34, height: selected ? 42 : 34)
                                        }
                                        .frame(width: 44, height: 44)
                                    }
                                    .quranLiquidPress()
                                    .accessibilityLabel(option.title(for: lang))
                                }
                            }
                        }

                        Button {
                            guard canContinue else { return }
                            store.userFirstName = firstNameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                            store.userLastName = lastNameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                            QuranHaptics.soft()
                            focusedField = nil
                            onContinue()
                        } label: {
                            HStack(spacing: 7) {
                                Text(L.startButton(lang))
                                    .font(.system(size: 15, weight: .semibold))
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 13.5, weight: .semibold))
                            }
                            .foregroundStyle(t.primaryButtonLabel)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(t.primaryButtonFill, in: Capsule(style: .continuous))
                            .contentShape(Capsule(style: .continuous))
                        }
                        .quranLiquidPress(intensity: 0.95)
                        .disabled(!canContinue)
                        .opacity(canContinue ? 1.0 : 0.42)
                        .animation(QuranLiquidSpring.morph, value: canContinue)
                        .frame(maxWidth: 320)

                        Text(L.copyrightLine)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(t.secondaryInk.opacity(0.68))
                    }
                    .padding(.bottom, 22)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 16)
                }
                .padding(.horizontal, 24)
                .frame(minHeight: max(620, QuranDeviceMetrics.screenBounds.height - QuranDeviceMetrics.topSafeInset - QuranDeviceMetrics.bottomSafeInset))
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .onAppear {
            firstNameDraft = store.userFirstName
            lastNameDraft = store.userLastName
            withAnimation(.spring(response: 0.65, dampingFraction: 0.80).delay(0.05)) {
                appeared = true
            }
            withAnimation(.easeInOut(duration: 7.5).repeatForever(autoreverses: true)) {
                glowDrift = true
            }
        }
    }

    private func nameField(
        text: Binding<String>,
        placeholder: String,
        field: NameField,
        submitLabel: SubmitLabel,
        onSubmit: @escaping () -> Void
    ) -> some View {
        let t = theme.tokens
        let isActive = focusedField == field
        return TextField(placeholder, text: text)
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(t.primaryInk)
            .textInputAutocapitalization(.words)
            .autocorrectionDisabled()
            .submitLabel(submitLabel)
            .focused($focusedField, equals: field)
            .onSubmit(onSubmit)
            .padding(.horizontal, 16)
            .frame(height: 48)
            .background(t.elevatedSurface, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(isActive ? t.accent : t.hairline, lineWidth: isActive ? 1.4 : 0.85)
            )
            .animation(QuranLiquidSpring.morph, value: isActive)
    }
}
