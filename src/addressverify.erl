%% @author Marc Worrell <marc@worrell.nl>
%% @copyright 2026 Marc Worrell
%% @doc Manage address verification service accounts.
%% @end

%% Copyright 2026 Marc Worrell
%%
%% Licensed under the Apache License, Version 2.0 (the "License");
%% you may not use this file except in compliance with the License.
%% You may obtain a copy of the License at
%%
%%     http://www.apache.org/licenses/LICENSE-2.0
%%
%% Unless required by applicable law or agreed to in writing, software
%% distributed under the License is distributed on an "AS IS" BASIS,
%% WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
%% See the License for the specific language governing permissions and
%% limitations under the License.

-module(addressverify).
-moduledoc(#{
    zotonic_keywords => [
        "reference", "module", "site",
        "site_administrator", "integrator", "configuration",
        "api_and_integration", "oauth_2_0", "logging_and_monitoring"
    ]
}).
-moduledoc("
Run a private US address verification service for several websites sharing
one ZIP+4 dataset. Each website has its own OAuth2 key and usage counters.
`mod_address_verify` imports the data and matches addresses locally.
ZIP-Codes.com supplies the data and receives no address queries.

## Set up the service

1. Install `addressverify` and `zotonic_mod_address_verify` under `apps_user`.
   Use a dedicated PostgreSQL schema with `pg_trgm` available in `public`.
2. The site ships disabled. Set `hostname`, `dbschema`, `admin_password` and
   `{enabled, true}` in private site configuration. Serve it over HTTPS.
3. Sign in as an administrator at `/`. Open **Datasets and updates**, import
   the licensed state files and matching ZIP/city data, then activate the
   release. Configure automatic downloads on the same page.
4. Choose **Add user and OAuth2 key** for each calling website. Copy the
   hostname and key into its `mod_address_verify_client` settings. Test the
   saved connection before enabling checks. The key is shown only once.

## Access and monitoring

`m_addressverify_consumer` provisions accounts with `use.addressverify`.
This grants access to the readiness and address checks in `m_addressverify`.
The dataset module has separate permissions. Its admin page requires
`use.mod_address_verify` and changes also require `use.mod_admin_config`.

The administrator dashboard shows active coverage, update health and the
last successful and next scheduled updates. It reports today’s outcomes
per website and daily check totals for the last 14 days. Days start at
midnight UTC. The usage table stores counts and the last check time per
user and day, without addresses.
").

-mod_title("Address verification service").
-mod_prio(100).
-mod_depends([base, authentication, mod_oauth2, mod_acl_user_groups, mod_content_groups, admin, address_verify]).
-mod_schema(1).
-export([manage_schema/2, manage_data/2, event/2]).

-include_lib("zotonic_core/include/zotonic.hrl").

manage_schema(install, Context) ->
    z_db:q("create table if not exists addressverify_usage (
        user_id integer references rsc(id) on delete cascade,
        day date not null,
        checks bigint not null default 0,
        matches bigint not null default 0,
        suggestions bigint not null default 0,
        errors bigint not null default 0,
        last_check timestamptz not null default now(),
        primary key (user_id, day)
    )", Context),
    ok;
manage_schema(_, _) -> ok.

manage_data(install, Context) ->
    ok = m_config:set_value(seo, noindex, true, Context),
    m_addressverify_consumer:install(Context);
manage_data(_, _) -> ok.

%% @doc Handle administrator-only consumer dialogs; provisioning checks ACL again.
-spec event(#postback{} | #submit{}, z:context()) -> z:context().
event(#postback{message = consumer_new}, Context) ->
    case z_acl:is_admin(Context) andalso not z_acl:is_read_only(Context) of
        true ->
            z_render:dialog(?__("Add website / consumer", Context),
                "_dialog_addressverify_consumer_new.tpl", [], Context);
        false ->
            z_render:growl_error(?__("Only administrators can add consumers.", Context), Context)
    end;
event(#submit{message = consumer_create}, Context) ->
    case m_addressverify_consumer:create(z_context:get_q(<<"name">>, Context), Context) of
        {ok, Consumer} ->
            z_render:dialog(?__("Consumer created", Context),
                "_dialog_addressverify_consumer_key.tpl",
                [{consumer, Consumer}, {backdrop, static}], Context);
        {error, invalid_name} ->
            z_render:growl_error(?__("Enter a name of 1 to 128 characters.", Context), Context);
        {error, eacces} ->
            z_render:growl_error(?__("Only administrators can add consumers.", Context), Context);
        {error, _} ->
            z_render:growl_error(?__("Could not create the consumer. Please try again.", Context), Context)
    end;
event(#postback{message = {consumer_edit, [{id, Id}]}}, Context) ->
    consumer_dialog(Id, "_dialog_addressverify_consumer_edit.tpl", ?__("Update consumer", Context), Context);
event(#postback{message = {consumer_delete, [{id, Id}]}}, Context) ->
    consumer_dialog(Id, "_dialog_addressverify_consumer_delete.tpl", ?__("Delete consumer", Context), Context);
event(#submit{message = {consumer_update, [{id, Id}]}}, Context) ->
    Enabled = z_convert:to_bool(z_context:get_q(<<"enabled">>, Context)),
    KeyAction = case z_context:get_q(<<"key_action">>, Context) of
        <<"rotate">> -> rotate;
        <<"revoke">> -> revoke;
        _ -> keep
    end,
    case m_addressverify_consumer:update(Id, z_context:get_q(<<"name">>, Context), Enabled, KeyAction, Context) of
        {ok, #{token := _} = Consumer} ->
            z_render:dialog(?__("New OAuth2 key", Context),
                "_dialog_addressverify_consumer_key.tpl",
                [{consumer, Consumer}, {backdrop, static}], Context);
        {ok, _} ->
            z_render:wire({reload, []}, Context);
        {error, invalid_name} ->
            z_render:growl_error(?__("Enter a name of 1 to 128 characters.", Context), Context);
        {error, _} ->
            consumer_error(Context)
    end;
event(#submit{message = {consumer_delete_confirm, [{id, Id}]}}, Context) ->
    case m_addressverify_consumer:delete(Id, Context) of
        ok ->
            z_render:wire({reload, []}, Context);
        {error, _} ->
            consumer_error(Context)
    end.

consumer_dialog(Id, Template, Title, Context) ->
    case z_acl:is_read_only(Context) of
        true ->
            consumer_error(Context);
        false ->
            case m_addressverify_consumer:get(Id, Context) of
                {ok, Consumer} ->
                    z_render:dialog(Title, Template, [{consumer, Consumer}], Context);
                {error, _} ->
                    consumer_error(Context)
            end
    end.

consumer_error(Context) ->
    z_render:growl_error(?__("Could not change the consumer. Check your permissions and try again.", Context), Context).
