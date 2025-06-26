# FlowDriver - Coding Rules & Conventions

## Qt6/QML Specific Rules

### QML Component Structure
- Use declarative property bindings over imperative assignments
- Prefer `readonly property` for derived values
- Use `required property` for mandatory component inputs
- Components should be self-contained and reusable

### QML Naming Conventions
- Component files: PascalCase (e.g., `RequestBuilder.qml`)
- Property names: camelCase (e.g., `isConnected`)
- Signal names: camelCase with `on` prefix in handlers (e.g., `onClicked`)
- ID names: camelCase (e.g., `requestBuilder`)

### QML Layout Guidelines
- Use `Layout.fillWidth/fillHeight` over fixed dimensions
- Prefer `ColumnLayout/RowLayout` over manual positioning
- Use `spacing` property for consistent margins
- Implement responsive design with conditional visibility

### QML Performance Rules
- Use `Loader` for heavy components that aren't always visible
- Implement list delegates efficiently with reusable components
- Use `ListView.cacheBuffer` for long lists
- Prefer property bindings over JavaScript functions in loops

### C++/Qt Integration
- Expose C++ models via `Q_PROPERTY` and `Q_INVOKABLE`
- Use `QML_ELEMENT` for automatic registration
- Implement proper signal/slot connections
- Handle errors gracefully with proper error models

### UI/UX Standards
- Follow Material Design 3 principles for modern UI
- Use consistent color palette (primary, secondary, surface colors)
- Implement smooth animations (200-300ms duration)
- Provide visual feedback for all user interactions
- Support both light and dark themes

### Animation Guidelines
- Use `Behavior` for property changes
- Implement `SequentialAnimation` for complex transitions
- Use `PropertyAnimation` with easing curves
- Keep animations under 300ms for responsiveness

### Testing Rules
- QML components should be testable in isolation
- Use `TestCase` for QML unit tests
- Mock C++ dependencies in QML tests
- Test user interactions and property bindings

### Accessibility
- Provide `accessible.name` for all interactive elements
- Use proper focus handling with `FocusScope`
- Implement keyboard navigation
- Support screen readers with appropriate roles 