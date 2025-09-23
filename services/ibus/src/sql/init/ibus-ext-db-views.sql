create or replace view public.servers_view as
	select 
		s.id,
		s.name,
		st.name as server_type,
		s.update_thread_limit,
		s.is_available,
		s.update_priority,
		s.owner,
		sg.id as server_group_id,
		sg.name as server_group_name
	from public.servers as s
	inner join public.server_types as st on st.id = s.server_type
	left join public.server_groups as sg on s.server_group = sg.id;

create or replace view public.server_types_view as
	select 
		s.id,
		s.name,
		s.default_update_thread_limit
	from public.server_types as s;

create or replace view public.active_tasks_view as
	select
		t.id as task_id,
		srv_ag.name as agent_host,
		t.has_failed as task_failed,
		ib.name as infobase_name,
		srv_app.name as application_server,
		srv_db.name as database_server,
		h.last_heartbeat as last_heartbeat
	from public.tasks_in_progress as tip 
		inner join public.tasks as t on tip.id = t.id
		inner join public.servers as srv_ag on t.agent_host = srv_ag.id
		inner join public.servers as srv_app on t.application_server = srv_app.id
		inner join public.servers as srv_db on t.database_server = srv_db.id
		inner join public.infobases as ib on t.infobase = ib.id
		left join ( 
				select task, max(timestamp) as last_heartbeat
				from public.heartbeat
				group by task) as h
			on tip.id = h.task;
	
create or replace view public.infobases_subscriptions_view as
	select
		coalesce(sub.id, 0) as subscription_id,
		coalesce(sub.is_active, false) as subscription_is_active,
		coalesce(sub.site_id, 0) as site_id,
		cl.id as client_id,
		cl.sid as client_sid,
		ib.id as infobase_id,
		ib.name as infobase_name,
		ib.error_count as update_error_count,
		ib.external_id::varchar(36) as infobase_external_id,
		srv_app.name as application_server,
		srv_db.name as database_server,
		conf.name as configuration_name,
		ver.release as release,
		ver.subrelease as subrelease,
		ver.version as version,
		ver.build as build,
		ag.name as agent_group_name,
		ag.id as agent_group_id,
		srv_gr.name as app_server_group,
		srv_gr.id as app_server_group_id
	from
		public.infobases as ib 
		left outer join public.subscriptions as sub on sub.infobase = ib.id
		inner join public.clients as cl on cl.id = ib.client
		inner join public.servers as srv_app on ib.application_server = srv_app.id
		inner join public.servers as srv_db on ib.database_server = srv_db.id
		inner join public.configurations as conf on ib.configuration = conf.id
		inner join public.configuration_versions as ver on ib.version = ver.id
		inner join public.server_groups as srv_gr on srv_app.server_group = srv_gr.id
		inner join public.agent_groups as ag on srv_gr.agent_group = ag.id;

create or replace view public.agents_view as
	select
		agents.id as agent_id,
		agents.agent_group as agent_group_id,
		ag.name as agent_group_name,
		servers.name as agent_host,
		servers.update_thread_limit as host_update_thread_limit,
		servers.is_available as host_is_available,
		servers.update_priority as host_update_priority
	from public.agents
		inner join public.servers on servers.id = agents.host
		inner join public.agent_groups as ag on ag.id = agents.agent_group;

create or replace view public.configurations_view as
	select 
		conf.id as configuration_id, 
		conf.name as configuration_name,
		conf.is_available as configuration_is_available,
		conf.update_priority as configuration_update_priority,
		conf.internal_name as configuration_internal_name,
		conf.vendor as configuration_vendor,
		ver.id as version_id,
		ver.branch as branch_id,
		ver.release as release,
		ver.subrelease as subrelease,
		ver.version as version,
		ver.build as build
	from 
		public.configurations as conf 
		inner join public.latest_versions_of_configurations as lv on lv.configuration = conf.id
		inner join public.configuration_versions as ver on ver.id = lv.version;

create or replace view public.branches_view as
	select id, name, configuration, is_available
	from public.version_branches;

create or replace view public.versions_view as
	select id, branch, release, subrelease, version, build, is_available, update_priority
	from public.configuration_versions;

create or replace view public.agent_groups_view as
	select id, name, comment 
	from public.agent_groups;

create or replace view public.agent_group_members_view as
	select
		a.id as agent_id,
		s.name as agent_host,
		g.id as group_id,
		g.name as group_name
	from
		public.agents as a
		inner join public.agent_groups as g on a.agent_group = g.id
		inner join public.servers as s on s.id = a.host;

create or replace view public.servers_stat_of_not_updated_view as
	-- TODO: rename to subscriptions_with_old_configuration_versions
	with ts as ( 
		select 
			srv_app.name as application_server,
			srv_app.id as application_server_id,
			srv_db.name as database_server,
			srv_db.id as database_server_id,
			coalesce(srv_db.owner, 0) as dbms_hypervisor_id,
			coalesce(srv_hyp.name, 'Не указан') as dbms_hypervisor,
			coalesce(srv_hyp.is_available, false) as srv_hyp_is_available,
			coalesce(srv_hyp.update_thread_limit,0) as srv_hyp_update_thread_limit,
			srv_db.is_available as srv_db_is_available,
			srv_db.update_thread_limit as srv_db_update_thread_limit,
			srv_app.is_available as srv_app_is_available,
			srv_app.update_thread_limit as srv_app_update_thread_limit
		from infobases ib 
			inner join subscriptions as sub 
				on sub.infobase = ib.id and sub.is_active
			inner join latest_versions_of_configurations as lat_ver 
				on lat_ver.configuration = ib.configuration and lat_ver.version <> ib.version
			inner join servers as srv_app 
				on ib.application_server = srv_app.id
			inner join servers as srv_db 
				on ib.database_server = srv_db.id
			left outer join servers as srv_hyp 
				on srv_db.owner = srv_hyp.id)
	select 
		ts.application_server as server,
		'application_server' as type_server,
		ts.application_server_id as id,
		max(ts.srv_app_is_available::int) as is_available,
		max(ts.srv_app_update_thread_limit) as update_thread_limit,
		count(*) as number_of_not_updated  
	from ts as ts 
	group by application_server, application_server_id

	union all 

	select  
		ts.database_server,
		'database_server',
		ts.database_server_id,
		max(ts.srv_db_is_available::int),
		max(ts.srv_db_update_thread_limit),
		count(*) as number_of_not_updated
	from ts as ts 
	group by database_server, database_server_id

	union all

	select 
		ts.dbms_hypervisor,
		'dbms_hypervisor', 
		ts.dbms_hypervisor_id,
		max(ts.srv_hyp_is_available::int),
		max(ts.srv_hyp_update_thread_limit),
		count(*) as number_of_not_updated
	from ts as ts 
	group by dbms_hypervisor, dbms_hypervisor_id;

create or replace view public.infobases_subscriptions_latest_releases_view as
	select
		coalesce(sub.id, 0) as subscription_id,
		sub.is_active as subscription_is_active,
		sub.site_id,
		cl.id as client_id,
		cl.sid as client_sid,
		ib.id as infobase_id,
		ib.name as infobase_name,
		ib.error_count as update_error_count,
		ib.external_id::varchar(36) as infobase_external_id,
		srv_app.name as application_server,
		srv_db.name as database_server,
		conf.name as configuration_name,
		conf.id as configuration_id,
		ver.release,
		ver.subrelease,
		ver.version,
		ver.build,
		coalesce(latest_version.release, 0) as latest_version_release,
		coalesce(latest_version.subrelease, 0) as latest_version_subrelease,
		coalesce(latest_version.version, 0) as latest_version_version,
		coalesce(latest_version.build, 0) as latest_version_build,
		latest_versions_of_configurations.configuration as latest_id_conf,
		case
			when ver.release <> coalesce(latest_version.release::integer, 0) then false
			when ver.subrelease <> coalesce(latest_version.subrelease::integer, 0) then false
			when ver.version <> coalesce(latest_version.version::integer, 0) then false
			when ver.build <> coalesce(latest_version.build::integer, 0) then false
			else true
		end as is_latest_version,
		ag.name as agent_group_name,
		concat_ws('.', ver.release, ver.subrelease, ver.version, ver.build) as full_version,
		concat_ws('.', latest_version.release, latest_version.subrelease, latest_version.version, 
			latest_version.build) as full_latest_version
	from public.infobases as ib
		inner join public.subscriptions sub on sub.infobase = ib.id and sub.is_active = true
		inner join public.clients as cl on cl.id = ib.client
		inner join public.servers as srv_app on ib.application_server = srv_app.id
		inner join public.servers as srv_db on ib.database_server = srv_db.id
		inner join public.configurations as conf on ib.configuration = conf.id
		inner join public.configuration_versions as ver on ib.version = ver.id
		left join latest_versions_of_configurations as latest_versions_of_configurations 
			on conf.id = latest_versions_of_configurations.configuration
		left join configuration_versions as latest_version 
			on latest_versions_of_configurations.version = latest_version.id
		inner join public.server_groups as srv_gr on srv_app.server_group = srv_gr.id
		inner join public.agent_groups as ag on srv_gr.agent_group = ag.id;

create or replace view public.server_groups_view as
	select 
		sg.id,
		sg.name,
		gt.name as group_type,
		gt.id as group_type_id,
		ns.number as namespace,
		ns.id as namespace_id,
		coalesce(ag.name, '')::varchar(200) as agent_group,
		coalesce(ag.id, 0) as agent_group_id,
		sg.comment 
	from public.server_groups as sg
		inner join public.namespaces as ns on ns.id = sg.namespace
		left join public.agent_groups as ag on ag.id = sg.agent_group
		inner join public.server_types as gt on gt.id = sg.group_type;

create or replace view public.namespaces_view as
	select id, number, comment, exclude_from_ns_matching 
	from public.namespaces;
