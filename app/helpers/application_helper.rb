module ApplicationHelper
  # Navbar link that marks itself as the current page: adds .active and aria-current="page".
  def nav_link_to(label, path, active: nil, **options)
    active = current_page?(path) if active.nil?
    classes = [ options.delete(:class), ("active" if active) ].compact.join(" ")
    link_to label, path, class: classes, "aria-current": ("page" if active), **options
  end

  def nav_link_block(path, active: nil, **options, &block)
    active = current_page?(path) if active.nil?
    classes = [ options.delete(:class), ("active" if active) ].compact.join(" ")
    link_to path, class: classes, "aria-current": ("page" if active), **options, &block
  end

  def icon(name, **options)
    tag.i(class: [ "bi", "bi-#{name}", options.delete(:class) ].compact.join(" "), "aria-hidden": true, **options)
  end

  # "Oct 2026", or a dash while Metron hasn't sent a date.
  def month_year(date) = date ? date.strftime("%b %Y") : "—"
end
