%% @author Marc Worrell <marc@worrell.nl>
%% @copyright 2026 Marc Worrell
%% @doc Check addresses using the active dataset.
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

-module(m_addressverify).
-moduledoc "Service API for authenticated websites with use.addressverify.
GET available tests access and dataset readiness. POST check accepts an address
map and returns the address_verify result. Only daily counts are retained.".

-behaviour(zotonic_model).
-export([m_get/3, m_post/3]).

m_get([<<"usage">> | Rest], _, Context) ->
    case z_acl:is_admin(Context) of
        true -> {ok, {usage(Context), Rest}};
        false -> {error, eacces}
    end;
m_get([<<"available">>], _, Context) ->
    case allowed(Context) of
        true -> {ok, {m_address_verify:available(Context), []}};
        false -> {error, eacces}
    end;
m_get(_, _, _) -> {error, unknown_path}.

m_post([<<"check">>], #{payload := Address}, Context) when is_map(Address) ->
    case allowed(Context) of
        true ->
            Result = m_address_verify:check(Address, Context),
            record_usage(Result, Context),
            Result;
        false -> {error, eacces}
    end;
m_post(_, _, _) -> {error, unknown_path}.

allowed(Context) ->
    is_integer(z_acl:user(Context)) andalso z_acl:is_allowed(use, addressverify, Context).

record_usage(Result, Context) ->
    Status = case Result of
        {ok, #{status := S}} -> S;
        {error, _} -> error
    end,
    z_db:q("
        insert into addressverify_usage as u (user_id, day, checks, matches, suggestions, errors)
        values ($1, (now() at time zone 'UTC')::date, 1, $2, $3, $4)
        on conflict (user_id, day) do update set
            checks=u.checks+1, matches=u.matches+excluded.matches,
            suggestions=u.suggestions+excluded.suggestions,
            errors=u.errors+excluded.errors, last_check=now()",
        [z_acl:user(Context), count(Status, matched), count(Status, suggested), count(Status, error)], Context).

count(S, S) -> 1;
count(_, _) -> 0.

%% Include quiet days so a chart always spans the same two weeks.
usage(Context) ->
    Rows = z_db:q("
        with days as (
            select (now() at time zone 'UTC')::date - n as day
            from generate_series(0, 13) as n
        )
        select to_char(d.day, 'DD Mon'), coalesce(sum(u.checks), 0)::bigint,
               coalesce(sum(u.matches), 0)::bigint, coalesce(sum(u.suggestions), 0)::bigint,
               coalesce(sum(u.errors), 0)::bigint
        from days d left join addressverify_usage u on u.day = d.day
        group by d.day order by d.day", Context),
    {_, Checks, Matches, Suggestions, Errors} = lists:last(Rows),
    Peak = lists:max([N || {_, N, _, _, _} <- Rows]),
    #{
        checks => Checks, matches => Matches, suggestions => Suggestions,
        unresolved => Checks - Matches - Suggestions - Errors, errors => Errors,
        total => lists:sum([N || {_, N, _, _, _} <- Rows]),
        days => [#{label => Label, count => N, height => round(N * 100 / max(1, Peak))}
                 || {Label, N, _, _, _} <- Rows]
    }.
