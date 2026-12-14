{% if m.acl.is_admin %}
{% with m.address_verify.status, m.addressverify.usage as status, usage %}
    <div class="av-freshness">
        {% if status.active %}<span class="av-tag av-good">{_ Ready to check _}</span>
        {% else %}<a class="av-warning" href="{% url admin_address_verify %}">{_ Activate a dataset to start checking addresses _}</a>{% endif %}
        <span>{_ Updated _} {{ now|date:"j M H:i:s T" }}</span>
    </div>
    <section class="av-strip" aria-label="{_ Service status _}">
        <div>
            <span>{_ Active dataset _}</span>
            <strong>{{ status.active.label|default:_"No dataset activated"|escape }}</strong>
        </div>
        <div>
            <span>{_ Coverage _}</span>
            <strong title="{{ status.active.coverage|join:", "|escape }}">
                {% if status.active %}{{ status.active.coverage|length }} / 62
                    {% if status.active.coverage|length < 5 %} · {{ status.active.coverage|join:", "|escape }}{% endif %}
                {% else %}—{% endif %}
            </strong>
        </div>
        <div><span>{_ Automatic updates _}</span>
            <strong>{% if status.updates_health == `disabled` %}{_ Disabled _}
                {% elseif status.updates_health == `up_to_date` %}{_ Up to date _}
                {% elseif status.updates_health == `running` %}{_ Updating _}
                {% elseif status.updates_health == `pending` %}{_ Scheduled _}
                {% elseif status.updates_health == `awaiting_activation` %}{_ Awaiting activation _}
                {% elseif status.updates_health == `not_configured` %}{_ Setup needed _}
                {% else %}<span class="av-warning">{_ Update overdue or failed _}</span>{% endif %}</strong>
        </div>
        <div><span>{_ Last successful update _}</span>
            <strong>{% if status.last_success %}{{ status.last_success|to_integer|to_date|date:"j M Y H:i T" }}{% else %}{_ None yet _}{% endif %}</strong>
        </div>
        <div><span>{_ Next scheduled update _}</span>
            <strong>{% if status.updates_enabled and status.next_update %}{{ status.next_update|date:"j M Y H:i T" }}{% else %}{_ Not scheduled _}{% endif %}</strong>
        </div>
    </section>
    <section class="av-metrics" aria-label="{_ Today’s activity _}">
        <article><h2>{_ Address checks _}</h2><strong>{{ usage.checks|format_integer }}</strong><p>{_ Today across all websites (UTC) _}</p></article>
        <article><h2>{_ Matches _}</h2><strong>{{ usage.matches|format_integer }}</strong><p>{_ No correction needed _}</p></article>
        <article><h2>{_ Suggestions _}</h2><strong>{{ usage.suggestions|format_integer }}</strong><p>{_ Corrections offered for review _}</p></article>
        <article><h2>{_ Unconfirmed _}</h2><strong>{{ usage.unresolved|format_integer }}</strong><p>{_ No confident match _}</p></article>
    </section>
    <div class="av-charts">
        <section class="av-panel">
            <div class="av-panel-heading">
                <h2>{_ Daily checks _}</h2>
                <span>{_ Last 14 days (UTC) _} · {{ usage.total|format_integer }} {_ total _}</span>
            </div>
            <div class="av-chart">
                {% for day in usage.days %}
                    <div class="av-day" title="{{ day.label|escape }} · {{ day.count }}">
                        <strong>{{ day.count|format_integer }}</strong>
                        <svg viewBox="0 0 32 100" preserveAspectRatio="none" aria-hidden="true">
                            <rect y="{{ 100 - day.height }}" height="{{ day.height }}" width="32" />
                        </svg>
                        <span>{{ day.label|escape }}</span>
                    </div>
                {% endfor %}
            </div>
        </section>
        <section class="av-panel">
            <div class="av-panel-heading"><h2>{_ Check outcomes _}</h2><span>{_ Today (UTC) _}</span></div>
            {% include "_addressverify_meter.tpl" title=_"Matches" value=usage.matches total=usage.checks %}
            {% include "_addressverify_meter.tpl" title=_"Suggestions" value=usage.suggestions total=usage.checks %}
            {% include "_addressverify_meter.tpl" title=_"Unconfirmed" value=usage.unresolved total=usage.checks %}
            {% include "_addressverify_meter.tpl" title=_"Service errors" value=usage.errors total=usage.checks %}
        </section>
    </div>
    <section class="av-panel" id="websites">
        <div class="av-panel-heading">
            <div><h2>{_ Connected websites _}</h2><p>{_ Counts are for today (UTC). Each website has its own user and key. _}</p></div>
            {% if not m.acl.is_read_only %}
                {% button class="btn btn-primary" text=_"Add user and OAuth2 key" postback=`consumer_new` delegate=`addressverify` %}
            {% endif %}
        </div>
        <div class="av-table-scroll">
            <table>
                <thead><tr>
                    <th>{_ Website _}</th><th>{_ Access _}</th><th>{_ Last check _}</th>
                    <th>{_ Checks _}</th><th>{_ Matches _}</th><th>{_ Suggestions _}</th><th>{_ Errors _}</th><th></th>
                </tr></thead>
                <tbody>
                {% for consumer in m.addressverify_consumer.list %}
                    <tr>
                        <td>{{ consumer.description|escape }}</td>
                        <td>{% if not consumer.has_key %}{_ No key _}{% elseif consumer.is_enabled %}<span class="av-tag av-good">{_ Enabled _}</span>{% else %}{_ Disabled _}{% endif %}</td>
                        <td>{{ consumer.last_check|date:"Y-m-d H:i T"|default:"—" }}</td>
                        <td>{{ consumer.checks|default:0 }}</td><td>{{ consumer.matches|default:0 }}</td>
                        <td>{{ consumer.suggestions|default:0 }}</td><td>{{ consumer.errors|default:0 }}</td>
                        <td class="text-right">
                            {% if not m.acl.is_read_only %}
                                {% button class="btn btn-default btn-sm" text=_"Edit" postback={consumer_edit id=consumer.id} delegate=`addressverify` %}
                                {% button class="btn btn-default btn-sm av-delete" text=_"Delete" postback={consumer_delete id=consumer.id} delegate=`addressverify` %}
                            {% endif %}
                        </td>
                    </tr>
                {% empty %}
                    <tr><td colspan="8">{_ Add a website to issue its first key. _}</td></tr>
                {% endfor %}
                </tbody>
            </table>
        </div>
    </section>
{% endwith %}
{% endif %}
