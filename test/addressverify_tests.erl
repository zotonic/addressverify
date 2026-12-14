%% @author Marc Worrell <marc@worrell.nl>
%% @copyright 2026 Marc Worrell
%% @doc Verify service permissions and aggregate usage.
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

-module(addressverify_tests).
-include_lib("eunit/include/eunit.hrl").
-include_lib("zotonic_core/include/zotonic.hrl").

service_permissions_test() ->
    Anonymous = #context{db = {test_pool, z_db_pgsql}},
    Customer = Anonymous#context{user_id = 42},
    Other = Anonymous#context{user_id = 43},
    Modules = [z_acl, m_address_verify, z_db],
    lists:foreach(fun(M) -> meck:new(M, [no_link]) end, Modules),
    try
        meck:expect(z_acl, user, fun(#context{user_id = Id}) -> Id end),
        meck:expect(z_acl, is_allowed, fun(use, addressverify, C) -> C =:= Customer end),
        meck:expect(z_acl, is_admin, fun(_) -> false end),
        meck:expect(m_address_verify, available, fun(C) when C =:= Customer -> true end),
        meck:expect(m_address_verify, check, fun(_, C) when C =:= Customer -> {ok, #{status => suggested}} end),
        meck:expect(z_db, q, fun(_, Args, C) when C =:= Customer ->
            ?assertEqual([42, 0, 1, 0], Args),
            1
        end),
        Msg = #{payload => #{<<"city">> => <<"Test City">>}},
        lists:foreach(fun(C) ->
            ?assertEqual({error, eacces}, m_addressverify:m_get([<<"available">>], #{}, C)),
            ?assertEqual({error, eacces}, m_addressverify:m_post([<<"check">>], Msg, C))
        end, [Anonymous, Other]),
        ?assertEqual({error, eacces}, m_addressverify_consumer:list(Customer)),
        ?assertEqual({error, eacces}, m_addressverify:m_get([<<"usage">>], #{}, Customer)),
        ?assertEqual({ok, {true, []}}, m_addressverify:m_get([<<"available">>], #{}, Customer)),
        ?assertMatch({ok, #{status := suggested}}, m_addressverify:m_post([<<"check">>], Msg, Customer)),
        ?assertEqual(1, meck:num_calls(z_db, q, '_'))
    after
        lists:foreach(fun meck:unload/1, Modules)
    end.

dashboard_test() ->
    Admin = #context{user_id = 1, db = {test_pool, z_db_pgsql}},
    meck:new(z_acl, [no_link]),
    meck:new(z_db, [no_link]),
    try
        meck:expect(z_acl, is_admin, fun(C) -> C =:= Admin end),
        meck:expect(z_db, q, fun(_, C) when C =:= Admin ->
            [{<<"01 May">>, 5, 5, 0, 0}, {<<"02 May">>, 10, 4, 3, 1}]
        end),
        {ok, {Stats, []}} = m_addressverify:m_get([<<"usage">>], #{}, Admin),
        ?assertMatch(#{total := 15, checks := 10, unresolved := 2, errors := 1,
            days := [#{height := 50}, #{height := 100}]}, Stats)
    after
        meck:unload(z_db),
        meck:unload(z_acl)
    end.
