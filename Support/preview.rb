# frozen_string_literal: true

require 'cgi'
require 'uri'

module Gemtext
  def self.escape(text)
    CGI.escapeHTML(text)
  end

  def self.safe_url?(url)
    # Permit relative links and ordinary resource links, never active content.
    return false if url.match?(/[\x00-\x20\x7f]/)
    scheme = url[/\A([a-z][a-z0-9+.-]*):/i, 1]
    scheme.nil? || %w[gemini gopher http https mailto file titan].include?(scheme.downcase)
  end

  def self.render(source)
    html = +''
    pre = nil
    alt = nil
    in_list = false
    source.each_line do |original|
      line = original.sub(/\r?\n\z/, '')
      if line.start_with?('```')
        if pre
          html << "<pre aria-label=\"#{escape(alt)}\"><code>#{escape(pre)}</code></pre>\n"
          pre = nil
        else
          html << "</ul>\n" if in_list
          in_list = false
          pre = +''
          alt = line[3..-1].strip
        end
        next
      end
      if pre
        pre << original.gsub(/\r\n/, "\n")
        next
      end
      if in_list && !line.start_with?('* ')
        html << "</ul>\n"
        in_list = false
      end
      case line
      when /\A=>[ \t]*([^ \t]*)(?:[ \t]+(.*))?\z/
        url, label = Regexp.last_match(1), Regexp.last_match(2)
        label = url if label.nil? || label.empty?
        content = if !url.empty? && safe_url?(url)
                    "<a href=\"#{escape(url)}\">#{escape(label)}</a>"
                  else
                    escape(label)
                  end
        html << "<div class=\"link\">↗ #{content}</div>\n"
      when /\A(\#{1,3})[ \t]*(.*)\z/
        level, title = Regexp.last_match(1).length, Regexp.last_match(2)
        html << "<h#{level}>#{escape(title)}</h#{level}>\n"
      when /\A\* (.*)\z/
        html << "<ul>\n" unless in_list
        in_list = true
        html << "<li>#{escape(Regexp.last_match(1))}</li>\n"
      when /\A>[ \t]?(.*)\z/
        html << "<blockquote>#{escape(Regexp.last_match(1))}</blockquote>\n"
      else
        html << "<div class=\"text\">#{line.empty? ? '<br>' : escape(line)}</div>\n"
      end
    end
    html << "</ul>\n" if in_list
    html << "<pre aria-label=\"#{escape(alt)}\"><code>#{escape(pre)}</code></pre>\n" if pre
    html
  end

  def self.document(source, path = nil)
    title = path && !path.empty? ? File.basename(path) : 'Gemtext Preview'
    base = if path && !path.empty?
             # Encode filenames as UTF-8 bytes, preserving path separators.
             encoded = File.expand_path(path).b.bytes.map do |byte|
               char = byte.chr
               char.match?(/[A-Za-z0-9._~\/-]/) ? char : format('%%%02X', byte)
             end.join
             "<base href=\"file://#{encoded}\">"
           else
             ''
           end
    <<~HTML
      <!doctype html>
      <html lang="en"><head><meta charset="utf-8">
      <meta name="viewport" content="width=device-width, initial-scale=1">
      <meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'">
      <title>#{escape(title)}</title>#{base}
      <style>
      :root { color-scheme: light dark; }
      body { max-width: 44em; margin: 2em auto; padding: 0 1.5em; font: 18px/1.6 system-ui, sans-serif; overflow-wrap: break-word; }
      h1,h2,h3 { line-height: 1.25; margin: 1em 0 .5em; }
      .text,.link { min-height: 1.6em; }
      a { color: #2263ac; }
      ul { margin: 0; padding-left: 1.5em; }
      blockquote { margin: 0; padding-left: 1em; border-left: .2em solid #888; }
      pre { font: 14px/1.5 Menlo, monospace; white-space: pre; overflow-x: auto; overflow-wrap: normal; padding: 1em; background: rgba(128,128,128,.12); }
      @media (prefers-color-scheme: dark) { a { color: #8be9fd; } }
      </style></head><body>
      #{render(source)}
      </body></html>
    HTML
  end
end

if $PROGRAM_NAME == __FILE__
  STDIN.set_encoding(Encoding::UTF_8)
  STDOUT.set_encoding(Encoding::UTF_8)
  print Gemtext.document(STDIN.read, ENV['TM_FILEPATH'])
end
