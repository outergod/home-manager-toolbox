## ADDED Requirements

### Requirement: Element links open in Element
In the Hyprland session, `io.element.desktop:` and `element://` links opened in the browser SHALL be handed to Element, so that a login started in Element and completed in the browser returns to Element.

#### Scenario: Login redirect returns to Element
- **WHEN** a login is started in Element and confirmed on the homeserver's page in Zen
- **THEN** Zen hands the redirect to Element without an "unknown protocol" error, and Element is logged in

#### Scenario: Element link from a page
- **WHEN** an `element://` or `io.element.desktop:` link on a web page is clicked in Zen
- **THEN** Zen offers to open it in Element, or opens it there, instead of reporting an unknown protocol

#### Scenario: Handler survives activation
- **WHEN** `home-manager switch` runs again
- **THEN** the desktop portal still reports both schemes as supported
