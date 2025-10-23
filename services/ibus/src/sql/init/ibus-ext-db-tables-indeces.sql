-- TODO: replace serial with GENERATED AS IDENTITY (the same, but: 
--    1. sql standard compliant 
--    2. you can't accidentally insert some value in id and forget to change sequence
--    3. serial column requires the INSERT privilege on the table and the USAGE privilege on the underlying sequence. 
--      This is not needed for tables using an identity columns. Granting the INSERT privilege is enough.)
-- Identity
-- An identity column is automatically marked as NOT NULL
-- An identity column, however, does not guarantee uniqueness. (A sequence normally returns unique
	-- values, but a sequence could be reset, or values could be inserted manually into the identity column). 
-- Adding a primary key will automatically create a unique B-tree index on the column or group of columns listed in 
	-- the primary key, and will force the column(s) to be marked NOT NULL.

create table agents
(
	id 						serial 		not null,
	host 					int 			not null,
	token 				varchar 	not null, -- позволяет однозначно идентифицировать конкретный экземпляр агента
	agent_group 	int 			not null,
	primary key (id)
);
create unique index on public.agents using btree (host);
create unique index on public.agents using btree (token);

create table agent_groups
(
	id			int 			generated always as identity,
	name		varchar(200) 	not null,
	comment		text,
	primary key (id)
);

create table clients
(
	id		serial			not null,
	sid		varchar(60)		not null,
	primary key (id)
);
create unique index on public.clients using btree (sid);

create table configurations
(
	id					serial			not null,
	internal_name		varchar(100)	not null,
	name				varchar(100)	not null,
	is_available		boolean			not null,
	update_priority		smallint		not null default 0,
	vendor				varchar(200)	not null,
	primary key (id)
);
create unique index on public.configurations using btree (name);

create table configuration_versions
(
	id						serial		not null,
	branch					int			not null,
	release					smallint	not null,
	subrelease				smallint	not null,
	version					smallint	not null,
	build					smallint	not null,
	is_available			boolean		not null,
	update_priority			int			not null,
	full_version_sort_key 	bigint 		not null generated always as 
		((release::bigint * 1000000000000) + (subrelease::bigint * 100000000) + 
		(version::bigint * 10000) + build::bigint) stored,
	primary key (id)
);
create index on public.configuration_versions using btree (release, subrelease, version, build);
create unique index on public.configuration_versions using btree (branch, release, subrelease, version, build); -- TODO: correct unique index should be with conf_id instead of branch_id
create index configuration_versions_full_version_sort_key_idx on public.configuration_versions 
	using btree (full_version_sort_key);

create table event_types
(
	id						serial			not null,
	name					varchar(100)	not null,
	description_template 	text,	-- i probably planned to use this to transmit only parameters and not
									-- all the text of descriptions. won't use it for now
	primary key (id)
);
create unique index on public.event_types using btree (name);

create table heartbeat
(
	task		int			not null,
	timestamp	timestamp	not null,
	primary key (task, timestamp)
);

create table infobases
(
	id						serial			not null,
	client					int				not null,
	name					varchar(100)	not null,
	configuration			int				not null,
	version					int				not null,
	application_server		int				not null,
	database_server			int				not null,
	error_count				int				not null default 0,
	external_id				uuid,
	backoff_till			timestamp		default null,
	backoff_next_increment	interval		default null,
	primary key (id)
);
create index on public.infobases using btree (client);
create index on public.infobases using btree (version);
create unique index on public.infobases using btree (client, name);
create unique index on public.infobases using btree (external_id);
-- create index on public.infobases using btree (application_server);
-- create index on public.infobases using btree (database_server);

create table latest_versions_of_configurations
(
	configuration	int		not null,
	version			int		not null,
	primary key (configuration)
);

create table latest_versions_of_branches
(
	branch		int		not null,
	version		int		not null,
	primary key (branch)
);

-- create table one_time_tasks --не для mvp
-- (
-- );

create table servers
(
	id						serial			not null,
	name					varchar(100)	not null,
	server_type				int				not null,
	update_thread_limit		smallint		not null,
	is_available			boolean			not null default true,
	update_priority			int				not null default 0,
	owner					int,
	server_group 			int,
	primary key (id)
);
create unique index on public.servers using btree (name, server_type);
create index on public.servers using btree (owner);

create table server_types
(
	id								serial			not null,
	name							varchar(50)		not null,
	default_update_thread_limit		smallint		not null,
	primary key (id)
);
create unique index on public.server_types using btree (name);

create table settings
(
	name			setting		not null,
	value_type		integer		not null, -- 0 = boolean; 1 = int ; 2 = interval
	value_b			boolean,
	value_i			integer,
	value_inval		interval,
	primary key (name)
);

create table subscriptions
(
	id							serial						not null,
	client						int							not null,
	infobase					int							not null,
	is_active					boolean						not null default true,
	created						timestamp with time zone	not null,
	updated						timestamp with time zone	not null,
	priority_update_ban_till	timestamp with time zone, 
	site_id						int							null,
	primary key (id)
);
create index on public.subscriptions using btree (client);
create index on public.subscriptions using btree (is_active);
create unique index on public.subscriptions using btree (infobase);
create unique index on public.subscriptions using btree (site_id);

create table tasks
(
	id					serial			not null,
	infobase			int				not null,
	agent				int				not null,
	created				timestamp		not null,
	has_failed			boolean			not null default false,
	priority_update		boolean			not null default false,
	target_version		varchar(19)		not null,
	application_server	int				not null,
	database_server		int				not null,
	agent_host			int				not null,
	primary key (id)
);
create index on public.tasks using btree (infobase);
create index on public.tasks using btree (has_failed);
create index on public.tasks using btree (id, agent);
create index on public.tasks using btree (id, agent_host);
create index on public.tasks using btree (id, has_failed);
create index tasks_infobase_created_desc_idx on public.tasks using btree (infobase, created desc);

create table tasks_in_progress
(
	id			int		not null,
	infobase	int		not null,
	primary key (id)
);
create unique index on public.tasks_in_progress using btree (infobase);

create table update_history_errors
(
	infobase			int			not null,
	task				int			not null,
	date				timestamp	not null,
	description			text		not null,
	error_code			int,
	error_description	text,
	error_stage			uuid,
	error_step			uuid,
	primary key (infobase, task, date)
);
create index on public.update_history_errors using btree (infobase);
create index on public.update_history_errors using btree (task);
create index on public.update_history_errors using btree (error_stage);
create index on public.update_history_errors using btree (error_step);

create table update_history_stage_events
(
	stage		uuid		not null,
	event_type	int			not null,
	date		timestamp	not null,
	primary key (stage, event_type)
);

create table update_history_stages
(
	id					uuid			not null,
	task				int				not null,
	current_version		varchar(19),
	target_version		varchar(19),
	primary key (id)
);
create index on public.update_history_stages using btree (task);

create table update_history_step_events
(
	id				uuid		not null,
	task			int			not null,
	event_type		int			not null,
	stage			uuid		not null,
	date			timestamp	not null,
	description		text		not null,
	primary key (id)
);
create unique index on public.update_history_step_events using btree (stage, event_type);
create index on public.update_history_step_events using btree (task);

create table update_history_task_events
(
	task			int			not null,
	event_type		int			not null,
	date			timestamp	not null,
	description		text		not null,
	current_version	varchar(19), -- текст, а не ссылка, т.к. сервис может не знать о версии, доступной автоматизатору
	target_version	varchar(19), -- авторегистрацию версий сделать не получится, т.к. требуется премодерация и настройки
	stages_planned	int,
	primary key (task, event_type)
);

create table user_activity
(
	infobase			int			not null,
	date				date		not null,
	has_user_activity	boolean		not null,
	number_of_users		int			not null,
	number_of_actions	int			not null,
	primary key (infobase, date)
);

create table version_branches
(
	id				serial			not null,
	name			varchar(100)	not null,
	configuration	int				not null,
	is_available	boolean			not null,
	primary key (id)
);
create unique index on public.version_branches using btree (configuration, name);

create table server_groups
(
	id 						int 	generated always as identity,
	name 					varchar(200) 	not null,
	group_type 		int 	not null,
	namespace 		int 	not null,
	agent_group 	int,
	comment 			text 	null,
	primary key (id)
);
create index on public.server_groups using btree (group_type, agent_group);

create table namespaces
(
	id 			int 	generated always as identity,
	number 		int 	not null,
	comment 	text 	null,
	exclude_from_ns_matching boolean not null default false,
	primary key (id)
);
create unique index on public.namespaces using btree (number);