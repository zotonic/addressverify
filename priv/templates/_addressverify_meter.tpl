<div class="av-outcome">
    <span>{{ title }}</span>
    <meter min="0" max="{{ total|default:1 }}" value="{{ value }}" aria-label="{{ title|escape }}"></meter>
    <strong>{{ value|format_integer }}</strong>
</div>
