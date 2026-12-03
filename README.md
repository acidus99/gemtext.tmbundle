# Gemtext for TextMate

Syntax highlighting and live preview for `.gmi`, `.gemini`, and `.gemtext` files in TextMate 2.

## Install

```sh
mkdir -p "$HOME/Library/Application Support/TextMate/Bundles"
git clone https://github.com/acidus99/gemtext.tmbundle.git \
  "$HOME/Library/Application Support/TextMate/Bundles/Gemtext.tmbundle"
```

Restart TextMate if needed, then open a Gemtext file. Select **Gemtext** as its language if necessary.

## Preview

Choose **Bundles → Gemtext → Show Live Preview** or press **⌃⌥⌘P**. The preview updates as you type, including unsaved edits. Close it to stop.

The optional **Gemtext Dark** theme adds distinct colors for Gemtext line types. Choose it under **View → Theme**.

Uses macOS's `/usr/bin/ruby`; no extra packages required. Preview styling varies from Gemini clients.

[MIT license](LICENSE).
