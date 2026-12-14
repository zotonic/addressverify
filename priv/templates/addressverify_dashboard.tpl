{% extends "admin_base.tpl" %}
{% block title %}{_ Address verification service _}{% endblock %}
{% block bodyclass %}addressverify{% endblock %}
{% block head_extra %}{% lib "css/addressverify.css" %}{% endblock %}

{% block navigation %}
<nav class="av-nav" aria-label="{_ Main navigation _}">
    <a href="{% url home %}" class="av-brand"><span aria-hidden="true">⌖</span> {_ Address verification _}</a>
    <a href="#websites">{_ Websites _}</a>
    <a href="{% url admin_address_verify %}">{_ Datasets and updates _}</a>
    <a href="{% url admin_oauth2_apps %}">{_ OAuth2 clients _}</a>
    <a href="{% url admin %}">{_ Site administration _}</a>
    <a href="{% url logoff %}">{_ Log out _}</a>
</nav>
{% endblock %}

{% block content %}
{% if m.acl.is_admin %}
<main class="av-dashboard">
    <header class="av-heading">
        <div>
            <p class="av-eyebrow">{_ US ADDRESS VERIFICATION _}</p>
            <h1>{_ Service overview _}</h1>
            <p>{_ ZIP+4 range checks and website activity _}</p>
        </div>
        <div class="av-refresh">
            {% button id="av-refresh" text=_"Refresh now" action={update target="av-status" template="_addressverify_status.tpl"} %}
            <label><input id="av-live" type="checkbox" checked> {_ Auto-refresh every 30 seconds _}</label>
        </div>
    </header>
    <div id="av-status">{% include "_addressverify_status.tpl" %}</div>
</main>
{% endif %}
{% endblock %}

{% block js_extra %}{% lib "js/addressverify.js" %}{% endblock %}
