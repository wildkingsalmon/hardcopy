<?php
/**
 * Template Name: Hardcopy Landing Page
 *
 * Drop this file into your WordPress theme folder, then create a new page
 * and select "Hardcopy Landing Page" as the template.
 *
 * Or use as standalone: just upload to your server and access directly.
 */

// If running in WordPress, we can use WP functions
$is_wordpress = function_exists('wp_head');
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Hardcopy — Local Audio Transcription for macOS</title>
    <meta name="description" content="Secure, local audio recording and transcription. No cloud. No accounts. Your data stays on your Mac.">

    <?php if ($is_wordpress): ?>
        <?php wp_head(); ?>
    <?php endif; ?>

    <style>
        :root {
            --gunmetal: #212933;
            --gunmetal-light: #2B3338;
            --terminal-green: #00FF66;
            --terminal-green-dim: rgba(0, 255, 102, 0.15);
            --text-primary: #E8E8E8;
            --text-secondary: #888;
        }

        /* Reset WordPress styles for this page */
        .hardcopy-page,
        .hardcopy-page * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }

        .hardcopy-page {
            font-family: 'SF Mono', 'Monaco', 'Inconsolata', 'Fira Code', monospace;
            background: var(--gunmetal);
            color: var(--text-primary);
            line-height: 1.6;
            min-height: 100vh;
        }

        .hardcopy-page a {
            color: inherit;
        }

        .hc-container {
            max-width: 900px;
            margin: 0 auto;
            padding: 0 24px;
        }

        /* Header */
        .hc-header {
            padding: 24px 0;
            border-bottom: 1px solid var(--gunmetal-light);
        }

        .hc-logo {
            font-size: 14px;
            font-weight: 600;
            letter-spacing: 3px;
            color: var(--terminal-green);
        }

        /* Hero */
        .hc-hero {
            padding: 120px 0 80px;
            text-align: center;
        }

        .hc-hero-icon {
            width: 80px;
            height: 80px;
            background: var(--terminal-green-dim);
            border-radius: 16px;
            display: flex;
            align-items: center;
            justify-content: center;
            margin: 0 auto 32px;
        }

        .hc-hero-icon svg {
            width: 40px;
            height: 40px;
            fill: var(--terminal-green);
        }

        .hardcopy-page h1 {
            font-size: 48px;
            font-weight: 700;
            letter-spacing: 6px;
            margin-bottom: 16px;
            color: var(--text-primary);
        }

        .hc-tagline {
            font-size: 18px;
            color: var(--text-secondary);
            margin-bottom: 48px;
        }

        .hc-cta-group {
            display: flex;
            gap: 16px;
            justify-content: center;
            flex-wrap: wrap;
        }

        .hc-btn {
            display: inline-flex;
            align-items: center;
            gap: 8px;
            padding: 16px 32px;
            font-family: inherit;
            font-size: 14px;
            font-weight: 600;
            letter-spacing: 1px;
            text-decoration: none;
            border-radius: 8px;
            transition: all 0.2s;
            border: none;
            cursor: pointer;
        }

        .hc-btn-primary {
            background: var(--terminal-green);
            color: var(--gunmetal);
        }

        .hc-btn-primary:hover {
            background: #00CC52;
            transform: translateY(-2px);
            color: var(--gunmetal);
        }

        .hc-btn-secondary {
            background: var(--gunmetal-light);
            color: var(--text-primary);
            border: 1px solid #444;
        }

        .hc-btn-secondary:hover {
            border-color: var(--terminal-green);
            color: var(--text-primary);
        }

        /* App Preview */
        .hc-preview {
            padding: 60px 0;
        }

        .hc-preview-window {
            background: var(--gunmetal-light);
            border-radius: 12px;
            border: 1px solid #3a3f44;
            overflow: hidden;
            box-shadow: 0 24px 48px rgba(0, 0, 0, 0.4);
        }

        .hc-window-header {
            display: flex;
            align-items: center;
            gap: 8px;
            padding: 12px 16px;
            background: #1a1f24;
            border-bottom: 1px solid #3a3f44;
        }

        .hc-window-dot {
            width: 12px;
            height: 12px;
            border-radius: 50%;
        }

        .hc-window-dot.red { background: #ff5f56; }
        .hc-window-dot.yellow { background: #ffbd2e; }
        .hc-window-dot.green { background: #27ca40; }

        .hc-window-title {
            flex: 1;
            text-align: center;
            font-size: 12px;
            color: var(--text-secondary);
            letter-spacing: 2px;
        }

        .hc-window-content {
            padding: 48px;
        }

        .hc-mock-ui {
            text-align: center;
        }

        .hc-mock-icon {
            width: 64px;
            height: 64px;
            background: var(--terminal-green-dim);
            border-radius: 12px;
            margin: 0 auto 24px;
            display: flex;
            align-items: center;
            justify-content: center;
        }

        .hc-mock-icon svg {
            width: 32px;
            height: 32px;
            fill: var(--terminal-green);
        }

        .hc-mock-title {
            font-size: 24px;
            font-weight: 700;
            letter-spacing: 4px;
            margin-bottom: 8px;
        }

        .hc-mock-subtitle {
            color: var(--text-secondary);
            font-size: 14px;
            margin-bottom: 32px;
        }

        .hc-mock-features {
            display: flex;
            flex-direction: column;
            gap: 12px;
            max-width: 320px;
            margin: 0 auto;
        }

        .hc-mock-feature {
            display: flex;
            align-items: center;
            gap: 12px;
            padding: 12px 16px;
            background: rgba(255, 255, 255, 0.03);
            border-radius: 6px;
            text-align: left;
        }

        .hc-mock-feature-icon {
            color: var(--terminal-green);
            font-size: 16px;
        }

        .hc-mock-feature-text {
            font-size: 12px;
            letter-spacing: 1px;
        }

        .hc-mock-feature-desc {
            font-size: 11px;
            color: var(--text-secondary);
            letter-spacing: 0;
        }

        /* Features */
        .hc-features {
            padding: 80px 0;
        }

        .hc-section-label {
            font-size: 12px;
            letter-spacing: 3px;
            color: var(--terminal-green);
            margin-bottom: 16px;
        }

        .hardcopy-page h2 {
            font-size: 32px;
            font-weight: 700;
            letter-spacing: 2px;
            margin-bottom: 48px;
            color: var(--text-primary);
        }

        .hc-feature-grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));
            gap: 24px;
        }

        .hc-feature-card {
            background: var(--gunmetal-light);
            border-radius: 8px;
            padding: 32px;
            border: 1px solid #3a3f44;
        }

        .hc-feature-card h3 {
            font-size: 14px;
            letter-spacing: 2px;
            margin-bottom: 12px;
            display: flex;
            align-items: center;
            gap: 12px;
            color: var(--text-primary);
        }

        .hc-feature-card h3 span {
            color: var(--terminal-green);
        }

        .hc-feature-card p {
            color: var(--text-secondary);
            font-size: 14px;
            line-height: 1.7;
        }

        /* How it works */
        .hc-how-it-works {
            padding: 80px 0;
            border-top: 1px solid var(--gunmetal-light);
        }

        .hc-steps {
            display: flex;
            flex-direction: column;
            gap: 32px;
        }

        .hc-step {
            display: flex;
            gap: 24px;
            align-items: flex-start;
        }

        .hc-step-number {
            width: 48px;
            height: 48px;
            background: var(--terminal-green-dim);
            border-radius: 8px;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 18px;
            font-weight: 700;
            color: var(--terminal-green);
            flex-shrink: 0;
        }

        .hc-step-content h3 {
            font-size: 16px;
            letter-spacing: 1px;
            margin-bottom: 8px;
            color: var(--text-primary);
        }

        .hc-step-content p {
            color: var(--text-secondary);
            font-size: 14px;
        }

        .hc-hotkey {
            display: inline-flex;
            gap: 4px;
            margin-top: 12px;
        }

        .hc-key {
            background: var(--gunmetal-light);
            border: 1px solid rgba(0, 255, 102, 0.5);
            padding: 8px 12px;
            border-radius: 6px;
            font-size: 14px;
            color: var(--text-primary);
        }

        /* Ethos */
        .hc-ethos {
            padding: 80px 0;
            border-top: 1px solid var(--gunmetal-light);
        }

        .hc-ethos-content {
            max-width: 600px;
        }

        .hc-ethos-content p {
            color: var(--text-secondary);
            font-size: 16px;
            line-height: 1.8;
            margin-bottom: 24px;
        }

        .hc-ethos-content strong {
            color: var(--text-primary);
        }

        /* Download */
        .hc-download {
            padding: 80px 0;
            text-align: center;
            border-top: 1px solid var(--gunmetal-light);
        }

        .hc-download h2 {
            margin-bottom: 16px;
        }

        .hc-download p {
            color: var(--text-secondary);
            margin-bottom: 32px;
        }

        .hc-system-req {
            font-size: 12px;
            color: var(--text-secondary);
            margin-top: 24px;
        }

        /* Footer */
        .hc-footer {
            padding: 48px 0;
            border-top: 1px solid var(--gunmetal-light);
            text-align: center;
        }

        .hc-footer-links {
            display: flex;
            justify-content: center;
            gap: 32px;
            margin-bottom: 24px;
        }

        .hc-footer-links a {
            color: var(--text-secondary);
            text-decoration: none;
            font-size: 14px;
            transition: color 0.2s;
        }

        .hc-footer-links a:hover {
            color: var(--terminal-green);
        }

        .hc-copyright {
            font-size: 12px;
            color: var(--text-secondary);
        }

        /* Responsive */
        @media (max-width: 600px) {
            .hardcopy-page h1 {
                font-size: 32px;
                letter-spacing: 4px;
            }

            .hc-hero {
                padding: 80px 0 60px;
            }

            .hc-window-content {
                padding: 32px 24px;
            }

            .hc-step {
                flex-direction: column;
                gap: 16px;
            }
        }
    </style>
</head>
<body class="hardcopy-page">
    <header class="hc-header">
        <div class="hc-container">
            <div class="hc-logo">HARDCOPY</div>
        </div>
    </header>

    <section class="hc-hero">
        <div class="hc-container">
            <div class="hc-hero-icon">
                <svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
                    <path d="M18 8h-1V6c0-2.76-2.24-5-5-5S7 3.24 7 6v2H6c-1.1 0-2 .9-2 2v10c0 1.1.9 2 2 2h12c1.1 0 2-.9 2-2V10c0-1.1-.9-2-2-2zm-6 9c-1.1 0-2-.9-2-2s.9-2 2-2 2 .9 2 2-.9 2-2 2zm3.1-9H8.9V6c0-1.71 1.39-3.1 3.1-3.1 1.71 0 3.1 1.39 3.1 3.1v2z"/>
                </svg>
            </div>
            <h1>HARDCOPY</h1>
            <p class="hc-tagline">Your voice. Your machine. No cloud.</p>
            <div class="hc-cta-group">
                <a href="#download" class="hc-btn hc-btn-primary">
                    <svg width="16" height="16" viewBox="0 0 24 24" fill="currentColor">
                        <path d="M19 9h-4V3H9v6H5l7 7 7-7zM5 18v2h14v-2H5z"/>
                    </svg>
                    DOWNLOAD FOR MAC
                </a>
                <a href="https://github.com/benmorrison/hardcopy" class="hc-btn hc-btn-secondary" target="_blank" rel="noopener">
                    <svg width="16" height="16" viewBox="0 0 24 24" fill="currentColor">
                        <path d="M12 0C5.37 0 0 5.37 0 12c0 5.31 3.435 9.795 8.205 11.385.6.105.825-.255.825-.57 0-.285-.015-1.23-.015-2.235-3.015.555-3.795-.735-4.035-1.41-.135-.345-.72-1.41-1.23-1.695-.42-.225-1.02-.78-.015-.795.945-.015 1.62.87 1.845 1.23 1.08 1.815 2.805 1.305 3.495.99.105-.78.42-1.305.765-1.605-2.67-.3-5.46-1.335-5.46-5.925 0-1.305.465-2.385 1.23-3.225-.12-.3-.54-1.53.12-3.18 0 0 1.005-.315 3.3 1.23.96-.27 1.98-.405 3-.405s2.04.135 3 .405c2.295-1.56 3.3-1.23 3.3-1.23.66 1.65.24 2.88.12 3.18.765.84 1.23 1.905 1.23 3.225 0 4.605-2.805 5.625-5.475 5.925.435.375.81 1.095.81 2.22 0 1.605-.015 2.895-.015 3.3 0 .315.225.69.825.57A12.02 12.02 0 0024 12c0-6.63-5.37-12-12-12z"/>
                    </svg>
                    VIEW SOURCE
                </a>
            </div>
        </div>
    </section>

    <section class="hc-preview">
        <div class="hc-container">
            <div class="hc-preview-window">
                <div class="hc-window-header">
                    <div class="hc-window-dot red"></div>
                    <div class="hc-window-dot yellow"></div>
                    <div class="hc-window-dot green"></div>
                    <div class="hc-window-title">HARDCOPY SETUP</div>
                    <div style="width: 52px;"></div>
                </div>
                <div class="hc-window-content">
                    <div class="hc-mock-ui">
                        <div class="hc-mock-icon">
                            <svg viewBox="0 0 24 24" fill="currentColor">
                                <path d="M18 8h-1V6c0-2.76-2.24-5-5-5S7 3.24 7 6v2H6c-1.1 0-2 .9-2 2v10c0 1.1.9 2 2 2h12c1.1 0 2-.9 2-2V10c0-1.1-.9-2-2-2zm-6 9c-1.1 0-2-.9-2-2s.9-2 2-2 2 .9 2 2-.9 2-2 2zm3.1-9H8.9V6c0-1.71 1.39-3.1 3.1-3.1 1.71 0 3.1 1.39 3.1 3.1v2z"/>
                            </svg>
                        </div>
                        <div class="hc-mock-title">HARDCOPY</div>
                        <div class="hc-mock-subtitle">Secure local transcription</div>
                        <div class="hc-mock-features">
                            <div class="hc-mock-feature">
                                <span class="hc-mock-feature-icon">&#9632;</span>
                                <div>
                                    <div class="hc-mock-feature-text">LOCAL PROCESSING</div>
                                    <div class="hc-mock-feature-desc">Audio never leaves your device</div>
                                </div>
                            </div>
                            <div class="hc-mock-feature">
                                <span class="hc-mock-feature-icon">&#9632;</span>
                                <div>
                                    <div class="hc-mock-feature-text">ZERO CLOUD</div>
                                    <div class="hc-mock-feature-desc">No accounts, no telemetry</div>
                                </div>
                            </div>
                            <div class="hc-mock-feature">
                                <span class="hc-mock-feature-icon">&#9632;</span>
                                <div>
                                    <div class="hc-mock-feature-text">YOUR DATA</div>
                                    <div class="hc-mock-feature-desc">Plain markdown files you control</div>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </section>

    <section class="hc-features">
        <div class="hc-container">
            <div class="hc-section-label">FEATURES</div>
            <h2>WHAT IT DOES</h2>
            <div class="hc-feature-grid">
                <div class="hc-feature-card">
                    <h3><span>&#9632;</span> RECORD</h3>
                    <p>Capture audio from your microphone or system audio. Record meetings, calls, voice notes—anything.</p>
                </div>
                <div class="hc-feature-card">
                    <h3><span>&#9632;</span> TRANSCRIBE</h3>
                    <p>Whisper AI runs entirely on your Mac. No internet required. Your audio never leaves your machine.</p>
                </div>
                <div class="hc-feature-card">
                    <h3><span>&#9632;</span> SUMMARIZE</h3>
                    <p>Optional AI summaries via Claude API. You provide your own key. We never see your data.</p>
                </div>
                <div class="hc-feature-card">
                    <h3><span>&#9632;</span> OWN</h3>
                    <p>Everything saves as plain markdown in ~/Hardcopy. Portable. Searchable. Yours forever.</p>
                </div>
            </div>
        </div>
    </section>

    <section class="hc-how-it-works">
        <div class="hc-container">
            <div class="hc-section-label">WORKFLOW</div>
            <h2>HOW IT WORKS</h2>
            <div class="hc-steps">
                <div class="hc-step">
                    <div class="hc-step-number">1</div>
                    <div class="hc-step-content">
                        <h3>PRESS THE HOTKEY</h3>
                        <p>Toggle recording from anywhere with a global keyboard shortcut.</p>
                        <div class="hc-hotkey">
                            <span class="hc-key">&#8984;</span>
                            <span class="hc-key">&#8679;</span>
                            <span class="hc-key">H</span>
                        </div>
                    </div>
                </div>
                <div class="hc-step">
                    <div class="hc-step-number">2</div>
                    <div class="hc-step-content">
                        <h3>RECORDING RUNS IN BACKGROUND</h3>
                        <p>A subtle menu bar indicator shows you're recording. Continue your meeting, call, or work normally.</p>
                    </div>
                </div>
                <div class="hc-step">
                    <div class="hc-step-number">3</div>
                    <div class="hc-step-content">
                        <h3>AUTOMATIC TRANSCRIPTION</h3>
                        <p>When you stop, Whisper transcribes locally. No upload. No waiting for cloud processing.</p>
                    </div>
                </div>
                <div class="hc-step">
                    <div class="hc-step-number">4</div>
                    <div class="hc-step-content">
                        <h3>MARKDOWN OUTPUT</h3>
                        <p>Clean transcript saved to ~/Hardcopy/transcripts. Works with Obsidian, Notion, or any text editor.</p>
                    </div>
                </div>
            </div>
        </div>
    </section>

    <section class="hc-ethos">
        <div class="hc-container">
            <div class="hc-section-label">PHILOSOPHY</div>
            <h2>WHY LOCAL?</h2>
            <div class="hc-ethos-content">
                <p>Every cloud transcription service has access to your audio. Your meetings. Your private conversations. Your medical appointments. Your therapy sessions.</p>
                <p><strong>We think that's insane.</strong></p>
                <p>Hardcopy runs Whisper AI directly on your Mac's Apple Silicon. Your audio never touches a server. There's no account to create. No data to leak. No terms of service granting rights to your recordings.</p>
                <p>The code is open source. You can verify exactly what it does. Build it yourself if you want.</p>
                <p><strong>Your voice. Your data. Your machine. That's it.</strong></p>
            </div>
        </div>
    </section>

    <section class="hc-download" id="download">
        <div class="hc-container">
            <div class="hc-section-label">GET STARTED</div>
            <h2>DOWNLOAD</h2>
            <p>Free and open source. No account required.</p>
            <a href="https://github.com/benmorrison/hardcopy/releases/latest" class="hc-btn hc-btn-primary">
                DOWNLOAD FOR MACOS
            </a>
            <p class="hc-system-req">Requires macOS 14.0+ (Sonoma) and Apple Silicon</p>
        </div>
    </section>

    <footer class="hc-footer">
        <div class="hc-container">
            <div class="hc-footer-links">
                <a href="https://github.com/benmorrison/hardcopy" target="_blank" rel="noopener">GitHub</a>
                <a href="https://github.com/benmorrison/hardcopy/issues" target="_blank" rel="noopener">Report Issue</a>
                <a href="https://benjaminmorrison.com">benjaminmorrison.com</a>
            </div>
            <p class="hc-copyright">Built by Benjamin Morrison. Powered by WhisperKit and Claude.</p>
        </div>
    </footer>

    <?php if ($is_wordpress): ?>
        <?php wp_footer(); ?>
    <?php endif; ?>
</body>
</html>
