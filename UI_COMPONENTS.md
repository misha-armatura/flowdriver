# FlowDriver UI Components

Современная библиотека QML компонентов, вдохновленная Apple Human Interface Guidelines, для кроссплатформенного приложения FlowDriver.

## 🎨 Дизайн-система

### Цветовая схема

- **Основной цвет**: `#34C759` (Apple Green) 
- **Дополнительный**: `#00C7BE` (Teal)
- **Фон**: `#FFFFFF` (Pure White)
- **Поверхности**: `#F2F2F7` (iOS Gray 6)
- **Ошибка**: `#FF453A` (Apple Red)
- **Предупреждение**: `#FF9F0A` (Apple Orange)
- **Информация**: `#007AFF` (Apple Blue)

### Принципы дизайна

- ✨ **Минимализм** - чистый, воздушный интерфейс
- 🎯 **Читаемость** - крупные кликабельные зоны
- 🔄 **Анимации** - плавные переходы между состояниями
- 📱 **Кроссплатформенность** - одинаковый вид на всех ОС
- 🌈 **Эмодзи** - для улучшения UX и понятности

## 📦 Компоненты

### AppButton

Современная кнопка с поддержкой эмодзи и различных вариантов.

```qml
AppButton {
    text: "Send Request"
    emoji: "🚀"
    variant: AppButton.Variant.Primary
    size: AppButton.Size.Medium
    loading: false
    onClicked: { /* действие */ }
}
```

**Варианты:**
- `Primary` - основная зеленая кнопка
- `Secondary` - вторичная серая кнопка  
- `Destructive` - красная кнопка для опасных действий
- `Plain` - только текст
- `Outline` - кнопка с границей

**Размеры:** Small, Medium, Large

### AppTextField

Поле ввода с floating label и валидацией.

```qml
AppTextField {
    label: "URL"
    emoji: "🌐"
    placeholderText: "https://api.example.com"
    clearable: true
    errorText: "Invalid URL format"
    variant: AppTextField.Variant.Filled
}
```

**Варианты:**
- `Filled` - белый фон с границей
- `Outlined` - прозрачный с толстой границей
- `Underlined` - минималистичный с нижней линией

### AppCard

Карточка контента с заголовком и эмодзи.

```qml
AppCard {
    emoji: "⚡"
    title: "API Request Builder"
    subtitle: "Build and test your API requests"
    variant: AppCard.Variant.Elevated
    interactive: true
    
    content: Component {
        // ваш контент
    }
}
```

**Варианты:**
- `Elevated` - с тенью
- `Outlined` - с границей
- `Filled` - с цветным фоном
- `Plain` - минимальный стиль

### AppComboBox

Выпадающий список с поддержкой эмодзи.

```qml
AppComboBox {
    label: "Protocol"
    emoji: "🔗"
    model: [
        {text: "🌐 REST", value: "REST", emoji: "🌐"},
        {text: "⚡ gRPC", value: "gRPC", emoji: "⚡"}
    ]
}
```

### AppDialog

Диалоговое окно с различными стилями представления.

```qml
AppDialog {
    variant: AppDialog.Variant.Modal
    emoji: "💬"
    dialogTitle: "Settings"
    dialogSubtitle: "Configure your preferences"
    
    contentComponent: Component {
        // содержимое диалога
    }
    
    footerComponent: Component {
        // кнопки действий
    }
}
```

**Варианты:**
- `Modal` - модальное окно
- `Sheet` - нижняя панель
- `Sidebar` - боковая панель
- `Popover` - всплывающее окно

## 🎯 Использование эмодзи

Эмодзи используются для улучшения понятности интерфейса:

### Протоколы
- 🌐 REST API
- ⚡ gRPC  
- 🔌 WebSocket
- 📡 ZeroMQ

### HTTP методы
- 📥 GET
- 📤 POST
- ✏️ PUT
- 🗑️ DELETE
- 🔧 PATCH

### Состояния
- 🚀 Отправить
- 🔗 Подключить
- 🔌 Отключить
- ⏳ Загрузка
- ✅ Успех
- ❌ Ошибка

### Интерфейс
- ⚙️ Настройки
- 📋 Документация
- 🔍 Поиск
- 💾 Сохранить
- 📁 Открыть файл

## 🔧 Настройка темы

Все компоненты используют единую систему тем:

```qml
// В main.qml
property QtObject theme: QtObject {
    property QtObject colors: Colors  // theme/Colors.qml
    property QtObject spacing: Spacing // theme/Spacing.qml  
    property QtObject typography: Typography // theme/Typography.qml
}
```

## 📱 Адаптивность

Компоненты автоматически адаптируются к размеру экрана:

- **Мобильные устройства**: компактные размеры
- **Планшеты**: средние размеры  
- **Десктоп**: полноразмерные компоненты

## 🌍 Кроссплатформенность

Компоненты протестированы на:

- ✅ Windows 10/11
- ✅ macOS 12+  
- ✅ Ubuntu 20.04+

## 🎬 Анимации

Все переходы используют Apple-стиль анимации:

- **Быстрые**: 150ms для hover эффектов
- **Средние**: 300ms для переходов
- **Медленные**: 500ms для сложных анимаций

## 📊 Демонстрация

Запустите `ComponentShowcase.qml` для просмотра всех компонентов:

```bash
qml ComponentShowcase.qml
```

## 🔮 Будущие улучшения

- [ ] Темная тема
- [ ] Дополнительные размеры компонентов
- [ ] Больше анимационных эффектов
- [ ] Поддержка RTL языков
- [ ] Accessibility улучшения

---

*Создано с ❤️ для современного API тестирования*