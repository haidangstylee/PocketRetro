import UIKit

final class MainViewController: UIViewController {
    private let chassisView = SpaceGrayChassisView()
    private let lcdBezel = UIView()
    private let powerLED = UIView()
    private let soundLED = UIView()
    private let lcdView = LCDMatrixView()
    private let statusBadge = UILabel()
    private let themeBadge = UILabel()
    private let soundButton = ConsoleActionButton()
    private let lightButton = ConsoleActionButton()
    private let modeButton = ConsoleActionButton()
    private let dpad = DPadControl()
    private let buttonA = ConsoleActionButton()
    private let buttonB = ConsoleActionButton()
    private let selectButton = ConsoleActionButton()
    private let menuButton = ConsoleActionButton()

    private var displayLink: CADisplayLink?
    private var lastFrameTime: CFTimeInterval = 0
    private var framebuffer = LCDFramebuffer()

    private var themeIndex = 0 {
        didSet {
            UserDefaults.standard.set(themeIndex, forKey: "pocketretro.themeIndex")
            applyTheme()
        }
    }

    private var currentMode: ConsoleMode = .menu
    private lazy var menuMode = MenuMode { [weak self] mode in
        self?.switchToMode(mode)
    }
    private let petMode = VirtualPetMode()
    private let snakeMode = SnakeMode()
    private let clockMode = DeskClockMode()
    private let ledMode = LEDMarqueeMode()

    private var activeController: ConsoleModeController {
        switch currentMode {
        case .menu: return menuMode
        case .pet: return petMode
        case .snake: return snakeMode
        case .clock: return clockMode
        case .led: return ledMode
        }
    }

    override var prefersStatusBarHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }

    override func viewDidLoad() {
        super.viewDidLoad()
        themeIndex = UserDefaults.standard.integer(forKey: "pocketretro.themeIndex") % LCDTheme.all.count

        ledMode.onRequestTextInput = { [weak self] existing in
            self?.presentLEDTextInput(current: existing)
        }

        setupUI()
        applyTheme()
        updateSoundIndicator()
        updateModeBadge()
        Haptics.prepare()
        ChiptuneAudio.shared.ensureRunning()

        // Boot straight into menu with a crisp retro chime
        activeController.onEnter()
        renderFrame(dt: 0, instant: true)
        startLoop()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        activeController.onExit()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UIApplication.shared.isIdleTimerDisabled = activeController.keepScreenAwake
    }

    deinit {
        displayLink?.invalidate()
    }

    // MARK: - Layout (optimized for iPhone 6s 375x667 and taller iPhones)

    private func setupUI() {
        chassisView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(chassisView)
        NSLayoutConstraint.activate([
            chassisView.topAnchor.constraint(equalTo: view.topAnchor),
            chassisView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            chassisView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            chassisView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])

        let safe = view.safeAreaLayoutGuide

        // Top engraved brand header
        let brandLabel = UILabel()
        brandLabel.translatesAutoresizingMaskIntoConstraints = false
        brandLabel.text = "POCKET RETRO • SPACE GRAY"
        brandLabel.font = UIFont(name: "Menlo-Bold", size: 11) ?? UIFont.boldSystemFont(ofSize: 11)
        brandLabel.textColor = UIColor(white: 0.78, alpha: 0.72)
        brandLabel.textAlignment = .center
        chassisView.addSubview(brandLabel)

        // Recessed dark anodized LCD bezel
        lcdBezel.translatesAutoresizingMaskIntoConstraints = false
        lcdBezel.backgroundColor = UIColor(red: 0.11, green: 0.12, blue: 0.14, alpha: 1)
        lcdBezel.layer.cornerRadius = 16
        lcdBezel.layer.borderWidth = 2
        lcdBezel.layer.borderColor = UIColor(white: 0.05, alpha: 0.9).cgColor
        lcdBezel.layer.shadowColor = UIColor.white.cgColor
        lcdBezel.layer.shadowOpacity = 0.08
        lcdBezel.layer.shadowOffset = CGSize(width: 0, height: 1)
        lcdBezel.layer.shadowRadius = 0
        chassisView.addSubview(lcdBezel)

        // Top bezel engraving
        let specLabel = UILabel()
        specLabel.translatesAutoresizingMaskIntoConstraints = false
        specLabel.text = "DOT MATRIX • 64x48 STN LCD"
        specLabel.font = UIFont(name: "Menlo", size: 8.5) ?? UIFont.systemFont(ofSize: 8.5, weight: .medium)
        specLabel.textColor = UIColor(white: 0.56, alpha: 0.85)
        specLabel.textAlignment = .center
        lcdBezel.addSubview(specLabel)

        // Power LED
        powerLED.translatesAutoresizingMaskIntoConstraints = false
        powerLED.layer.cornerRadius = 4.5
        powerLED.layer.borderWidth = 0.8
        powerLED.layer.borderColor = UIColor.black.cgColor
        lcdBezel.addSubview(powerLED)

        let ledLabel = UILabel()
        ledLabel.translatesAutoresizingMaskIntoConstraints = false
        ledLabel.text = "PWR"
        ledLabel.font = UIFont(name: "Menlo", size: 6.5) ?? UIFont.systemFont(ofSize: 6.5)
        ledLabel.textColor = UIColor(white: 0.55, alpha: 0.8)
        ledLabel.textAlignment = .center
        lcdBezel.addSubview(ledLabel)

        // LCD dot-matrix view (strict 4:3 aspect)
        lcdView.translatesAutoresizingMaskIntoConstraints = false
        lcdBezel.addSubview(lcdView)

        // Bottom bezel badges
        statusBadge.translatesAutoresizingMaskIntoConstraints = false
        statusBadge.font = UIFont(name: "Menlo-Bold", size: 9.5) ?? UIFont.boldSystemFont(ofSize: 9.5)
        statusBadge.textColor = UIColor(white: 0.72, alpha: 0.9)
        lcdBezel.addSubview(statusBadge)

        themeBadge.translatesAutoresizingMaskIntoConstraints = false
        themeBadge.font = UIFont(name: "Menlo-Bold", size: 9.5) ?? UIFont.boldSystemFont(ofSize: 9.5)
        themeBadge.textColor = UIColor(white: 0.65, alpha: 0.9)
        themeBadge.textAlignment = .right
        lcdBezel.addSubview(themeBadge)

        // Utility machined buttons (MODE, LIGHT, SOUND)
        let utilStack = UIStackView()
        utilStack.translatesAutoresizingMaskIntoConstraints = false
        utilStack.axis = .horizontal
        utilStack.distribution = .fillEqually
        utilStack.spacing = 12
        chassisView.addSubview(utilStack)

        configureUtilityButton(modeButton, title: "MODE", color: UIColor(red: 0.24, green: 0.26, blue: 0.29, alpha: 1))
        configureUtilityButton(lightButton, title: "LIGHT", color: UIColor(red: 0.24, green: 0.26, blue: 0.29, alpha: 1))
        configureUtilityButton(soundButton, title: "SOUND", color: UIColor(red: 0.24, green: 0.26, blue: 0.29, alpha: 1))

        modeButton.addTarget(self, action: #selector(didTapMode), for: .touchUpInside)
        lightButton.addTarget(self, action: #selector(didTapLight), for: .touchUpInside)
        soundButton.addTarget(self, action: #selector(didTapSound), for: .touchUpInside)

        soundLED.translatesAutoresizingMaskIntoConstraints = false
        soundLED.layer.cornerRadius = 3
        soundLED.isUserInteractionEnabled = false
        soundButton.addSubview(soundLED)

        utilStack.addArrangedSubview(modeButton)
        utilStack.addArrangedSubview(lightButton)
        utilStack.addArrangedSubview(soundButton)

        // D-Pad
        dpad.translatesAutoresizingMaskIntoConstraints = false
        dpad.onDirection = { [weak self] dir in
            self?.dispatch(dir)
        }
        chassisView.addSubview(dpad)

        // A / B circular buttons
        buttonB.translatesAutoresizingMaskIntoConstraints = false
        buttonB.baseColor = UIColor(red: 0.56, green: 0.14, blue: 0.28, alpha: 1)
        buttonB.setTitle("B", for: .normal)
        buttonB.addTarget(self, action: #selector(didTapB), for: .touchUpInside)
        chassisView.addSubview(buttonB)

        buttonA.translatesAutoresizingMaskIntoConstraints = false
        buttonA.baseColor = UIColor(red: 0.66, green: 0.16, blue: 0.30, alpha: 1)
        buttonA.setTitle("A", for: .normal)
        buttonA.addTarget(self, action: #selector(didTapA), for: .touchUpInside)
        chassisView.addSubview(buttonA)

        let abHint = UILabel()
        abHint.translatesAutoresizingMaskIntoConstraints = false
        abHint.text = "B: BACK   •   A: OK"
        abHint.font = UIFont(name: "Menlo", size: 8.5) ?? UIFont.systemFont(ofSize: 8.5)
        abHint.textColor = UIColor(white: 0.72, alpha: 0.65)
        abHint.textAlignment = .center
        chassisView.addSubview(abHint)

        // Bottom Select / Menu pill buttons
        let pillStack = UIStackView()
        pillStack.translatesAutoresizingMaskIntoConstraints = false
        pillStack.axis = .horizontal
        pillStack.spacing = 18
        pillStack.distribution = .fillEqually
        chassisView.addSubview(pillStack)

        configurePillButton(selectButton, title: "SELECT")
        configurePillButton(menuButton, title: "MENU")
        selectButton.addTarget(self, action: #selector(didTapSelect), for: .touchUpInside)
        menuButton.addTarget(self, action: #selector(didTapMenu), for: .touchUpInside)
        pillStack.addArrangedSubview(selectButton)
        pillStack.addArrangedSubview(menuButton)

        // Layout constraints
        NSLayoutConstraint.activate([
            brandLabel.topAnchor.constraint(equalTo: safe.topAnchor, constant: 12),
            brandLabel.centerXAnchor.constraint(equalTo: chassisView.centerXAnchor),

            lcdBezel.topAnchor.constraint(equalTo: brandLabel.bottomAnchor, constant: 10),
            lcdBezel.leadingAnchor.constraint(equalTo: chassisView.leadingAnchor, constant: 16),
            lcdBezel.trailingAnchor.constraint(equalTo: chassisView.trailingAnchor, constant: -16),

            specLabel.topAnchor.constraint(equalTo: lcdBezel.topAnchor, constant: 8),
            specLabel.centerXAnchor.constraint(equalTo: lcdBezel.centerXAnchor),

            lcdView.topAnchor.constraint(equalTo: specLabel.bottomAnchor, constant: 8),
            lcdView.leadingAnchor.constraint(equalTo: lcdBezel.leadingAnchor, constant: 24),
            lcdView.trailingAnchor.constraint(equalTo: lcdBezel.trailingAnchor, constant: -16),
            lcdView.heightAnchor.constraint(equalTo: lcdView.widthAnchor, multiplier: 0.75),

            powerLED.centerYAnchor.constraint(equalTo: lcdView.centerYAnchor, constant: -12),
            powerLED.leadingAnchor.constraint(equalTo: lcdBezel.leadingAnchor, constant: 7.5),
            powerLED.widthAnchor.constraint(equalToConstant: 9),
            powerLED.heightAnchor.constraint(equalToConstant: 9),

            ledLabel.topAnchor.constraint(equalTo: powerLED.bottomAnchor, constant: 3),
            ledLabel.centerXAnchor.constraint(equalTo: powerLED.centerXAnchor),

            statusBadge.topAnchor.constraint(equalTo: lcdView.bottomAnchor, constant: 8),
            statusBadge.leadingAnchor.constraint(equalTo: lcdView.leadingAnchor),
            statusBadge.bottomAnchor.constraint(equalTo: lcdBezel.bottomAnchor, constant: -9),

            themeBadge.centerYAnchor.constraint(equalTo: statusBadge.centerYAnchor),
            themeBadge.trailingAnchor.constraint(equalTo: lcdView.trailingAnchor),

            utilStack.topAnchor.constraint(equalTo: lcdBezel.bottomAnchor, constant: 20),
            utilStack.leadingAnchor.constraint(equalTo: chassisView.leadingAnchor, constant: 24),
            utilStack.trailingAnchor.constraint(equalTo: chassisView.trailingAnchor, constant: -24),
            utilStack.heightAnchor.constraint(equalToConstant: 32),

            soundLED.widthAnchor.constraint(equalToConstant: 6),
            soundLED.heightAnchor.constraint(equalToConstant: 6),
            soundLED.trailingAnchor.constraint(equalTo: soundButton.trailingAnchor, constant: -8),
            soundLED.centerYAnchor.constraint(equalTo: soundButton.centerYAnchor),

            dpad.topAnchor.constraint(equalTo: utilStack.bottomAnchor, constant: 32),
            dpad.leadingAnchor.constraint(equalTo: chassisView.leadingAnchor, constant: 22),
            dpad.widthAnchor.constraint(equalToConstant: 140),
            dpad.heightAnchor.constraint(equalToConstant: 140),

            buttonA.trailingAnchor.constraint(equalTo: chassisView.trailingAnchor, constant: -26),
            buttonA.centerYAnchor.constraint(equalTo: dpad.centerYAnchor, constant: -20),
            buttonA.widthAnchor.constraint(equalToConstant: 62),
            buttonA.heightAnchor.constraint(equalToConstant: 62),

            buttonB.trailingAnchor.constraint(equalTo: buttonA.leadingAnchor, constant: -14),
            buttonB.centerYAnchor.constraint(equalTo: dpad.centerYAnchor, constant: 20),
            buttonB.widthAnchor.constraint(equalToConstant: 62),
            buttonB.heightAnchor.constraint(equalToConstant: 62),

            abHint.topAnchor.constraint(equalTo: buttonB.bottomAnchor, constant: 14),
            abHint.centerXAnchor.constraint(equalTo: chassisView.trailingAnchor, constant: -94),

            pillStack.topAnchor.constraint(greaterThanOrEqualTo: dpad.bottomAnchor, constant: 24),
            pillStack.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -36),
            pillStack.centerXAnchor.constraint(equalTo: chassisView.centerXAnchor, constant: -16),
            pillStack.widthAnchor.constraint(equalToConstant: 168),
            pillStack.heightAnchor.constraint(equalToConstant: 28)
        ])
    }

    private func configureUtilityButton(_ button: ConsoleActionButton, title: String, color: UIColor) {
        button.translatesAutoresizingMaskIntoConstraints = false
        button.baseColor = color
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = UIFont(name: "Menlo-Bold", size: 10) ?? UIFont.boldSystemFont(ofSize: 10)
        button.layer.shadowOffset = CGSize(width: 0, height: 2.5)
    }

    private func configurePillButton(_ button: ConsoleActionButton, title: String) {
        button.translatesAutoresizingMaskIntoConstraints = false
        button.baseColor = UIColor(red: 0.16, green: 0.17, blue: 0.19, alpha: 1)
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = UIFont(name: "Menlo-Bold", size: 9) ?? UIFont.boldSystemFont(ofSize: 9)
        button.setTitleColor(UIColor(white: 0.78, alpha: 0.9), for: .normal)
        button.layer.shadowOffset = CGSize(width: 0, height: 2)
        button.transform = CGAffineTransform(rotationAngle: -0.18)
    }

    // MARK: - Actions

    @objc private func didTapA() {
        Haptics.press()
        dispatch(.a)
    }

    @objc private func didTapB() {
        Haptics.tap()
        dispatch(.b)
    }

    @objc private func didTapSelect() {
        Haptics.tap()
        dispatch(.select)
    }

    @objc private func didTapMenu() {
        Haptics.tap()
        if currentMode != .menu {
            switchToMode(.menu)
        } else {
            ChiptuneAudio.shared.play(.click)
        }
    }

    @objc private func didTapMode() {
        Haptics.press()
        let order: [ConsoleMode] = [.menu, .pet, .snake, .clock, .led]
        let idx = order.firstIndex(of: currentMode) ?? 0
        let next = order[(idx + 1) % order.count]
        switchToMode(next)
    }

    @objc private func didTapLight() {
        Haptics.tap()
        themeIndex = (themeIndex + 1) % LCDTheme.all.count
        ChiptuneAudio.shared.play(.lightToggle)
    }

    @objc private func didTapSound() {
        Haptics.tap()
        ChiptuneAudio.shared.isEnabled.toggle()
        updateSoundIndicator()
        if ChiptuneAudio.shared.isEnabled {
            ChiptuneAudio.shared.play(.select)
        }
    }

    private func dispatch(_ button: ConsoleButton) {
        let handled = activeController.handleButton(button)
        if !handled && button == .b && currentMode != .menu {
            switchToMode(.menu)
        }
        renderFrame(dt: 0, instant: false)
    }

    private func switchToMode(_ mode: ConsoleMode) {
        guard mode != currentMode else { return }
        activeController.onExit()
        currentMode = mode
        activeController.onEnter()
        UIApplication.shared.isIdleTimerDisabled = activeController.keepScreenAwake
        updateModeBadge()
        ChiptuneAudio.shared.play(.modeSwitch)
        renderFrame(dt: 0, instant: true)
    }

    private func applyTheme() {
        let theme = LCDTheme.all[themeIndex]
        lcdView.theme = theme
        themeBadge.text = "BL:\(theme.name)"
        if theme.ledActive {
            powerLED.backgroundColor = UIColor(red: 0.96, green: 0.28, blue: 0.22, alpha: 1)
            powerLED.layer.shadowColor = UIColor(red: 1, green: 0.25, blue: 0.18, alpha: 1).cgColor
            powerLED.layer.shadowRadius = 4
            powerLED.layer.shadowOpacity = 0.95
            powerLED.layer.shadowOffset = .zero
        } else {
            powerLED.backgroundColor = UIColor(red: 0.34, green: 0.12, blue: 0.11, alpha: 1)
            powerLED.layer.shadowOpacity = 0
        }
    }

    private func updateSoundIndicator() {
        let on = ChiptuneAudio.shared.isEnabled
        soundLED.backgroundColor = on
            ? UIColor(red: 0.35, green: 0.92, blue: 0.45, alpha: 1)
            : UIColor(white: 0.28, alpha: 0.8)
    }

    private func updateModeBadge() {
        statusBadge.text = "MODE: \(currentMode.shortName)"
    }

    private func presentLEDTextInput(current: String) {
        let alert = UIAlertController(
            title: "Nhập chữ chạy đèn LED",
            message: "Hỗ trợ đầy đủ tiếng Việt có dấu",
            preferredStyle: .alert
        )
        alert.addTextField { tf in
            tf.text = current
            tf.placeholder = "Ví dụ: Xin chào!"
            tf.clearButtonMode = .whileEditing
            tf.autocapitalizationType = .allCharacters
        }
        alert.addAction(UIAlertAction(title: "Huỷ", style: .cancel))
        alert.addAction(UIAlertAction(title: "Hiển thị", style: .default) { [weak self, weak alert] _ in
            let text = alert?.textFields?.first?.text ?? ""
            self?.ledMode.setMessage(text)
            self?.renderFrame(dt: 0, instant: true)
        })
        present(alert, animated: true)
    }

    // MARK: - Frame Loop (30 fps cap for cool battery life on iPhone 6s)

    private func startLoop() {
        lastFrameTime = CACurrentMediaTime()
        let link = CADisplayLink(target: self, selector: #selector(onDisplayLink(_:)))
        if #available(iOS 15.0, *) {
            link.preferredFrameRateRange = CAFrameRateRange(minimum: 20, maximum: 30, preferred: 30)
        } else {
            link.preferredFramesPerSecond = 30
        }
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    @objc private func onDisplayLink(_ link: CADisplayLink) {
        let now = link.timestamp
        let dt = min(0.1, max(0, now - lastFrameTime))
        lastFrameTime = now
        renderFrame(dt: dt, instant: false)
    }

    private func renderFrame(dt: TimeInterval, instant: Bool) {
        if dt > 0 {
            activeController.update(dt: dt)
        }
        activeController.render(into: &framebuffer)
        lcdView.present(framebuffer, instant: instant)
    }
}
