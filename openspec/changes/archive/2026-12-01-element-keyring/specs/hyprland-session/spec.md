## ADDED Requirements

### Requirement: Messenger secrets in the login keyring
Element SHALL store its secrets in the login keyring's Secret Service in the Hyprland session, and SHALL NOT ask to use weaker encryption. Its session SHALL survive restarts, however Element is started, without logging in again or unlocking a keyring.

#### Scenario: First start uses the keyring
- **WHEN** Element is started from the launcher in the Hyprland session with no keyring backend recorded yet
- **THEN** no dialog about an unsupported keyring or weaker encryption appears, and Element records `gnome_libsecret` as its backend

#### Scenario: Secret lives in the login collection
- **WHEN** Element has started once with the keyring
- **THEN** the Secret Service's `login` collection holds Element's safe-storage item

#### Scenario: Session survives a restart
- **WHEN** Element is quit and started again, from the launcher or by a command that doesn't pass `--password-store`
- **THEN** it opens logged in, its messages are readable, and no keyring prompt or weaker-encryption dialog appears
