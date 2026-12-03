require 'minitest/autorun'
require_relative '../Support/preview'

class GemtextPreviewTest < Minitest::Test
  def test_line_types
    result = Gemtext.render("#Title\n## Two\n### Three\n* one\n* two\n>quote\n=>gemini://gemi.dev/ Label\n")
    assert_includes result, '<h1>Title</h1>'
    assert_includes result, '<h2>Two</h2>'
    assert_includes result, '<h3>Three</h3>'
    assert_equal 1, result.scan('<ul>').length
    assert_equal 2, result.scan('<li>').length
    assert_includes result, '<blockquote>quote</blockquote>'
    assert_includes result, '<a href="gemini://gemi.dev/">Label</a>'
  end

  def test_plain_lines_and_empty_lines_are_not_joined
    result = Gemtext.render("first\nsecond\n\n\nlast")
    assert_equal 5, result.scan('class="text"').length
    assert_equal 2, result.scan('<br>').length
    assert_includes result, '>last</div>'
  end

  def test_preformatted_content_and_alt_text
    result = Gemtext.render("``` art\r\n\r\n# literal\r\n=> literal\r\n  <&>\r\n``` ignored\r\n# heading\r\n")
    assert_includes result, "<pre aria-label=\"art\"><code>\n# literal\n=&gt; literal\n  &lt;&amp;&gt;\n</code></pre>"
    assert_includes result, '<h1>heading</h1>'
    refute_includes result, 'ignored'
    refute_includes result, '<a '
  end

  def test_unclosed_and_four_backtick_fences
    result = Gemtext.render("```` description\n* literal")
    assert_includes result, '<code>* literal</code></pre>'
    refute_includes result, '<li>'
  end

  def test_markdown_and_indented_markers_stay_plain
    result = Gemtext.render("*emphasis* _text_ [link](url)\n # indented\n * indented\n *\n#### not a heading\n")
    refute_includes result, '<em>'
    refute_includes result, '<li>'
    assert_includes result, '<h3># not a heading</h3>'
    assert_equal 4, result.scan('class="text"').length
  end

  def test_links_and_escaping
    result = Gemtext.render("=>\t../test.gmi?a=1&b=2\tA <label>\n=> https://example.org/\n<script>alert(1)</script>\n")
    assert_includes result, 'href="../test.gmi?a=1&amp;b=2">A &lt;label&gt;</a>'
    assert_includes result, '>https://example.org/</a>'
    refute_includes result, '<script>'
  end

  def test_active_urls_and_empty_links_are_not_clickable
    %w[javascript:alert(1) JaVaScRiPt:alert(1) data:text/html,test vbscript:test].each do |url|
      refute_includes Gemtext.render("=> #{url} label\n"), '<a '
    end
    refute_includes Gemtext.render("=>\n"), '<a '
  end

  def test_lists_close_before_other_blocks_and_at_eof
    assert_includes Gemtext.render("* item\n# heading\n"), "</ul>\n<h1>"
    assert_includes Gemtext.render("* item\n```\nraw\n```\n"), "</ul>\n<pre"
    assert_match(%r{</ul>\n\z}, Gemtext.render('* item'))
  end

  def test_document_handles_unsaved_files_and_encodes_file_paths
    assert_includes Gemtext.document('hello'), '<title>Gemtext Preview</title>'
    refute_includes Gemtext.document('hello'), '<base '
    page = Gemtext.document('hello', '/tmp/a & é.gmi')
    assert_includes page, '<base href="file:///tmp/a%20%26%20%C3%A9.gmi">'
    assert_includes page, '<title>a &amp; é.gmi</title>'
  end
end
