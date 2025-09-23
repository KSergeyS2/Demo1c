do 
	$$
	declare
		rows_count int = 0;
		rec record = null;
		log_message varchar(500);
		is_char boolean = false;
	begin

		raise info 'Starting:';
		raise info '================';

		select data_type = 'character varying' into is_char from information_schema.columns 
		where table_schema = 'public' and table_name = 'infobases' and column_name = 'external_id';

		if is_char then

			-- 1. Подготовка значения поля "external_id" к формату uuid
			rows_count = 0;
			raise info '';
			raise notice '1. Updating rows of table "Infobases" (preparing values column "external_id") ...';
			raise info '--------------------------------------------------';
		
			for rec in update public.infobases set external_id = default where external_id is not null 
				and external_id not similar to '[0-9A-Fa-f]{8}(-[0-9A-Fa-f]{4}){3}-[0-9A-Fa-f]{12}' returning *
			loop
				rows_count = rows_count + 1;
				log_message = '';
				log_message = format('Updated row.Column(s) "name: %L"; "external_id: %L"; ', rec.name, rec.external_id);
				raise notice '%.', log_message;
			end loop;
			raise notice 'Total updated: % row(s) of table "Infobases" (preparing values column "external_id")', rows_count;

			-- 2. Преобразование типа значения поля "external_id" в uuid
			raise info '';
			raise notice '2. Updating type column "external_id" of table "Infobases" ...';
			raise info '--------------------------------------------------';
			drop view if exists public.infobases_subscriptions_view;
			drop view if exists public.infobases_subscriptions_latest_releases_view;
			alter table public.infobases 
			alter column external_id drop default,
			alter column external_id set data type uuid using external_id::uuid;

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
		
			raise notice 'Updated type column "external_id" of table "Infobases"';

		else
			raise notice 'The column "external_id" of table "Infobases" already has the type "uuid"';
		end if;

		raise info '';
		raise info '================';
		raise info 'Success.';

	exception 
		when others then
			raise exception 'Error: %', sqlerrm;
	end 
	$$;